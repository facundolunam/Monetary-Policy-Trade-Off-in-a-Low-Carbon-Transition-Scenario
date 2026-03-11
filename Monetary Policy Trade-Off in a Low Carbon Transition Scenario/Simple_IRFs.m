%% ========================================================================
%  SIMPLE IRF GENERATOR: PURE DYNARE OUTPUT (Corrected)
%  ========================================================================
clear; clc; close all;

%% 1. SETTINGS
model_mod  = 'Model.mod';           
shock_name = 'eps_tau_news';        
shock_size = 0.01;                  % Standard deviation of shock
IRF_periods = 40;

% Variables to plot
vars_to_save = {'y','c','i','pi','r','e','yB','pB','yG','qB','qG','n','lev','spB','spG'};

% Variable type for scaling
% 'pct' = percent deviation from SS
% 'ann' = annualized (multiply by 400 for quarterly rates)
% 'lev' = level deviation (no transformation)
var_type = containers.Map();
for k = 1:numel(vars_to_save), var_type(vars_to_save{k}) = 'pct'; end
var_type('pi')  = 'ann'; 
var_type('r')   = 'ann'; 
var_type('spB') = 'ann'; 
var_type('spG') = 'ann'; 

%% 2. DEFINE SCENARIOS
scenarios = struct();
scenarios(1).name = 'Std_Welfare'; scenarios(1).phipi=1.10; scenarios(1).phiy=0.15; scenarios(1).phie=0.00;
scenarios(2).name = 'Std_Loss';    scenarios(2).phipi=1.10; scenarios(2).phiy=0.10; scenarios(2).phie=0.00;
scenarios(3).name = 'Aug_Welfare'; scenarios(3).phipi=1.10; scenarios(3).phiy=0.30; scenarios(3).phie=0.075;
scenarios(4).name = 'Aug_Loss';    scenarios(4).phipi=1.40; scenarios(4).phiy=0.15; scenarios(4).phie=0.025;

%% 3. EXECUTION LOOP
base_code = fileread(model_mod);
saved_files = {};

fprintf('Starting IRF Computation...\n');

for k = 1:length(scenarios)
    spec = scenarios(k);
    fprintf('\n=== Scenario %d: %s (φ_π=%.2f, φ_y=%.2f, φ_e=%.3f) ===\n', ...
        k, spec.name, spec.phipi, spec.phiy, spec.phie);
    
    % A. Create modified mod file and run Dynare
    create_mod_file_irf(base_code, spec, shock_name, shock_size, IRF_periods);
    evalc('dynare Model_tmp_irf noclearall nolog nograph;');
    
    % B. Extract Data
    global oo_ M_
    ys = oo_.dr.ys;
    
    % Initialize output structure
    out = struct();
    out.t = (0:(IRF_periods-1))';
    out.vars = vars_to_save;
    out.mean = zeros(IRF_periods, length(vars_to_save));
    out.ss = zeros(1, length(vars_to_save));
    
    % C. Process Variables
    for j = 1:length(vars_to_save)
        vname = vars_to_save{j};
        
        % Get IRF field name
        field_name = [vname '_' shock_name];
        
        % Check if field exists
        if ~isfield(oo_.irfs, field_name)
            warning('Variable %s not found in IRFs. Skipping.', vname);
            continue;
        end
        
        % Get raw IRF (deviation from steady state at order=2)
        raw_irf = oo_.irfs.(field_name)(:);
        if length(raw_irf) > IRF_periods
            raw_irf = raw_irf(1:IRF_periods);
        elseif length(raw_irf) < IRF_periods
            raw_irf = [raw_irf; zeros(IRF_periods - length(raw_irf), 1)];
        end
        
        % Get steady state value
        idx_ss = find(strcmp(vname, M_.endo_names), 1);
        if isempty(idx_ss)
            warning('Variable %s not found in endo_names. Skipping.', vname);
            continue;
        end
        ss_val = ys(idx_ss);
        out.ss(j) = ss_val;
        
        % Scale based on variable type
        type = var_type(vname);
        
        if strcmp(type, 'pct')
            % Percent deviation from steady state
            if abs(ss_val) > 1e-9
                out.mean(:, j) = 100 * (raw_irf / ss_val);
            else
                % If SS is zero, report level deviation scaled by 100
                out.mean(:, j) = 100 * raw_irf;
            end
        elseif strcmp(type, 'ann')
            % Annualized percentage points (for quarterly rates)
            % Dynare reports quarterly rates, so multiply by 400 for annualized
            out.mean(:, j) = 400 * raw_irf;
        else
            % Level deviation
            out.mean(:, j) = raw_irf;
        end
        
        fprintf('  %s: SS=%.4f, IRF(1)=%.4f, Scaled(1)=%.4f\n', ...
            vname, ss_val, raw_irf(1), out.mean(1,j));
    end
    
    % Save results
    filename = [spec.name '_IRF.mat'];
    save(filename, 'out');
    saved_files{end+1} = filename;
    fprintf('Saved: %s\n', filename);
end

fprintf('\n=== All scenarios complete ===\n');

%% 4. PLOTTING
plot_irfs_comparison(saved_files, 'IRFs: Standard vs. Augmented Taylor Rules', ...
    {'y', 'c', 'i', 'pi', 'r', 'e', 'yB', 'pB', 'yG'}, 'IRF_RealEconomy.png');

plot_irfs_comparison(saved_files, 'IRFs: Financial Variables', ...
    {'qB', 'qG', 'n', 'lev', 'spB', 'spG'}, 'IRF_Financial.png');

%% ========================================================================
%  HELPER FUNCTIONS
%% ========================================================================

function create_mod_file_irf(base_code, spec, shock_name, shock_size, periods)
% Create modified mod file with specific Taylor rule parameters

    new_code = base_code;
    
    % 1. Override Taylor Rule Parameters
    params_str = sprintf(['phipi = %.8f;\n' ...
                          'phiy  = %.8f;\n' ...
                          'phie  = %.8f;'], spec.phipi, spec.phiy, spec.phie);
    
    % Insert after 'load par_ce;'
    new_code = regexprep(new_code, '(load par_ce;)', ['$1\n' params_str]);
    
    % 2. Remove existing shocks block
    new_code = regexprep(new_code, 'shocks\s*;.*?end\s*;', '', 'dotexceptnewline');
    
    % 3. Remove existing stoch_simul
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', '');
    
    % 4. Add clean shocks block (only the shock we want)
    shock_block = sprintf(['\nshocks;\n' ...
                           'var %s = %.8f^2;\n' ...
                           'end;\n'], shock_name, shock_size);
    
    % 5. Add stoch_simul command
    stoch_cmd = sprintf(['stoch_simul(order=2, pruning, irf=%d, ' ...
                         'nograph, noprint, nodisplay);'], periods);
    
    % 6. Combine
    new_code = [new_code, shock_block, '\n', stoch_cmd, '\n'];
    
    % 7. Write file
    fid = fopen('Model_tmp_irf.mod', 'w');
    fprintf(fid, '%s', new_code);
    fclose(fid);
end


function plot_irfs_comparison(files, plot_title, vars_plot, output_filename)
% Plot IRFs comparing multiple scenarios

    % Colors and styles for 4 scenarios
    colors = [0 0 0;           % Black - Std Welfare
              0.35 0.7 0.9;    % Cyan - Std Loss
              0.85 0.33 0.1;   % Orange - Aug Welfare
              0 0.62 0.45];    % Green - Aug Loss
    styles = {'-', ':', '--', '-.'};
    widths = [1.5, 1.5, 2.5, 1.5];
    labels = {'Std (Max Welf)', 'Std (Min L_{CB})', 'Aug (Max Welf)', 'Aug (Min L_{CB})'};

    % Title mapping
    titleMap = containers.Map();
    titleMap('y')   = 'Output';
    titleMap('c')   = 'Consumption';
    titleMap('i')   = 'Investment';
    titleMap('pi')  = 'Inflation';
    titleMap('r')   = 'Nominal Rate';
    titleMap('e')   = 'Emissions';
    titleMap('yB')  = 'Brown Output';
    titleMap('pB')  = 'Price Brown Goods';
    titleMap('yG')  = 'Green Output';
    titleMap('qB')  = 'Tobin Q (Brown)';
    titleMap('qG')  = 'Tobin Q (Green)';
    titleMap('n')   = 'Bank Net Worth';
    titleMap('lev') = 'Leverage';
    titleMap('spB') = 'Brown Spread';
    titleMap('spG') = 'Green Spread';

    % Load all data
    n_scenarios = length(files);
    data = cell(n_scenarios, 1);
    for k = 1:n_scenarios
        tmp = load(files{k});
        data{k} = tmp.out;
    end
    
    % Determine subplot layout
    nvars = numel(vars_plot);
    if nvars <= 3
        nrows = 1; ncols = 3;
    elseif nvars <= 6
        nrows = 2; ncols = 3;
    else
        nrows = 3; ncols = 3;
    end
    
    % Create figure
    figure('Name', plot_title, 'Color', 'w', 'Position', [100 100 1200 800]);
    h_leg = [];
    
    for j = 1:nvars
        var_name = vars_plot{j};
        subplot(nrows, ncols, j);
        hold on;
        
        for k = 1:n_scenarios
            % Find variable index
            idx = find(strcmp(data{k}.vars, var_name), 1);
            if ~isempty(idx)
                hp = plot(data{k}.t, data{k}.mean(:, idx), styles{k}, ...
                    'Color', colors(k,:), 'LineWidth', widths(k));
                if j == 1
                    h_leg = [h_leg; hp];
                end
            end
        end
        
        % Formatting
        hold off;
        grid on;
        box on;
        xlim([0, max(data{1}.t)]);
        yline(0, 'Color', [0.6 0.6 0.6], 'LineWidth', 0.5);
        
        % Title
        if isKey(titleMap, var_name)
            ttxt = titleMap(var_name);
        else
            ttxt = var_name;
        end
        title(ttxt, 'FontSize', 11, 'FontWeight', 'bold');
        
        % Y-axis label
        if ismember(var_name, {'pi', 'r', 'spB', 'spG'})
            ylabel('Ann. %', 'FontSize', 9);
        else
            ylabel('% Dev', 'FontSize', 9);
        end
        
        xlabel('Quarters', 'FontSize', 9);
    end
    
    % Legend at bottom
    legend(h_leg, labels, 'Location', 'southoutside', 'Orientation', 'horizontal', ...
        'FontSize', 10, 'Box', 'off');
    
    % Overall title
    sgtitle(plot_title, 'FontSize', 14, 'FontWeight', 'bold');
    
    % Save figure
    exportgraphics(gcf, output_filename, 'Resolution', 300);
    fprintf('Figure saved: %s\n', output_filename);
end