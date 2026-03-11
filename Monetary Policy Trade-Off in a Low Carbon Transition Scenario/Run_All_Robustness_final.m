%% ========================================================================
%  ROBUSTNESS ANALYSIS: OPTIMAL φ_e ACROSS PARAMETER SPECIFICATIONS
%  ========================================================================
%  
%  Strategy: Fix (φ_π, φ_y) at baseline optimal values, vary only φ_e
%  
%  USAGE:
%    Run_All_Robustness_final          % Run with default 2000 reps
%    Run_All_Robustness_final(1000)    % Run with 1000 reps
%  
%  OUTPUT:
%    - robustness_sig.mat, robustness_ies.mat, etc.
%    - Robustness_Tables.tex (LaTeX tables)
%  ========================================================================
function Run_All_Robustness_final(n_reps_in)

%% Settings
if nargin < 1 || isempty(n_reps_in)
    n_reps = 1000;
else
    n_reps = n_reps_in;
end

% Grid for φ_π (both optimal values from baseline results)
phipi_grid = [1.1, 1.5];

% Fixed φ_y (stable across scenarios)
phiy_fixed = 0.125;

% φ_e grid (Extended slightly to avoid corner solutions)
phie_grid = [ 0, 0.025, 0.05, 0.075, 0.10, 0.15, 0.20, 0.25]; 

% Shock settings
shock_name = 'eps_tau';
shock_size = 0.01;

% GIRF settings
T_burn = 200;
H = 40;

fprintf('========================================================================\n');
fprintf('  ROBUSTNESS ANALYSIS: OPTIMAL φ_e\n');
fprintf('========================================================================\n\n');
fprintf('Settings:\n');
fprintf('  φ_π grid: [%.2f, %.2f] (%d points)\n', phipi_grid(1), phipi_grid(end), length(phipi_grid));
fprintf('  Fixed: φ_y = %.2f\n', phiy_fixed);
fprintf('  φ_e grid: [%.2f : %.2f] (%d points)\n', min(phie_grid), max(phie_grid), length(phie_grid));
fprintf('  Replications: %d\n', n_reps);
fprintf('  Shock: %s, size = %.1f%%\n\n', shock_name, shock_size*100);

%% Initialize storage for all results
all_results = struct();

%% ========================================================================
%  1. RISK AVERSION (σ)
%  ========================================================================
fprintf('\n========================================\n');
fprintf('  1. RISK AVERSION (σ)\n');
fprintf('========================================\n');
param_name = 'sig';
param_values = [5, 10, 15, 20];
param_baseline = 10;
all_results.sig = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% ========================================================================
%  2. IES (ψ)
%  ========================================================================
fprintf('\n========================================\n');
fprintf('  2. IES (ψ)\n');
fprintf('========================================\n');
param_name = 'ies';
param_values = [0.5, 1.5, 2.0];
param_baseline = 1.5;
all_results.ies = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% ========================================================================
%  3. SHOCK SIZE
%  ========================================================================
fprintf('\n========================================\n');
fprintf('  3. SHOCK SIZE\n');
fprintf('========================================\n');
param_values = [0.005, 0.01, 0.02, 0.05];
param_baseline = 0.01;
all_results.shock_size = run_shock_size_robustness(param_values, param_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, T_burn, H);

%% ========================================================================
%  4. HABIT PERSISTENCE (ρ_c)
%  ========================================================================
fprintf('\n========================================\n');
fprintf('  4. HABIT PERSISTENCE (ρ_c)\n');
fprintf('========================================\n');
param_name = 'rhoc';
param_values = [0, 0.35, 0.7, 0.8];
param_baseline = 0.7; 
all_results.rhoc = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% ========================================================================
%  5. NO ABATEMENT SCENARIO
%  ========================================================================
fprintf('\n========================================\n');
fprintf('  5. NO ABATEMENT (ab = 0)\n');
fprintf('========================================\n');
all_results.no_abatement = run_no_abatement_robustness(...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% ========================================================================
%  SAVE ALL RESULTS
%  ========================================================================
save('robustness_all_results.mat', 'all_results', 'phipi_grid', 'phiy_fixed', ...
    'phie_grid', 'n_reps', 'shock_name', 'shock_size');
fprintf('\nAll results saved to robustness_all_results.mat\n');

%% ========================================================================
%  GENERATE SUMMARY TABLE
%  ========================================================================
print_summary_table(all_results);

%% ========================================================================
%  GENERATE LATEX TABLE
%  ========================================================================
generate_latex_table(all_results, phipi_grid, phiy_fixed, phie_grid, n_reps);

fprintf('\n========================================================================\n');
fprintf('  ROBUSTNESS ANALYSIS COMPLETE\n');
fprintf('========================================================================\n');

end  % End main function


%% ========================================================================
%  HELPER FUNCTIONS
%  ========================================================================


function results = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H)

    global M_ oo_ 
    
    n_params = length(param_values);
    n_phipi = length(phipi_grid);
    n_phie = length(phie_grid);
    
    results = struct();
    results.param_name = param_name;
    results.param_values = param_values;
    results.param_baseline = param_baseline;
    results.phipi_grid = phipi_grid;
    results.phie_grid = phie_grid;
    results.CE = nan(n_params, n_phipi, n_phie);
    results.LCB = nan(n_params, n_phipi, n_phie);
    results.max_CE = nan(n_params, 1);
    results.min_LCB = nan(n_params, 1);
    
    % Create Master Backup
    copyfile('Parameters.m', 'Parameters_Master_Backup.m');
    
    try
        for pp = 1:n_params
            param_val = param_values(pp);
            fprintf('\n--- %s = %.2f ---\n', param_name, param_val);
            
            % -----------------------------------------------------------
            % FIX 1: ROBUST REGEX (Handles "sig=10" and "sig = 10")
            % -----------------------------------------------------------
            file_content = fileread('Parameters_Master_Backup.m'); 
            
            % This pattern says: 
            % 1. Start of line (^\s*)
            % 2. Variable name
            % 3. Any amount of whitespace/equals/stuff (.*?)
            % 4. Ends with semicolon
            pattern = ['(?m)^\s*' param_name '\s*=.*?;'];
            new_line = sprintf('%s = %.8f;', param_name, param_val);
            
            % Check if we found it (Debugging)
            if isempty(regexp(file_content, pattern, 'once'))
                error('Could not find parameter "%s" in Parameters.m. Check spelling!', param_name);
            end
            
            % Replace
            file_content = regexprep(file_content, pattern, new_line);
            
            % Write to Parameters.m
            fid = fopen('Parameters.m', 'w');
            fprintf(fid, '%s', file_content);
            fclose(fid);
            
            % Sync and Run to update workspace
            rehash; 
            run('Parameters.m'); 
            
            % Recompute Steady State (Updates par_ce.mat)
            try
                run('ComputeSS_with_abatement.m');
            catch ME
                fprintf('  ERROR in steady state: %s\n', ME.message);
                continue;
            end
            
            % Load fresh weights
            load('par_ce.mat', 'betta', 'omega'); 
            beta_disc = betta;
            omega_param = omega;
            base_code = fileread('Model.mod');
            
            for ii = 1:n_phipi
                phipi_val = phipi_grid(ii);
                for ee = 1:n_phie
                    phie_val = phie_grid(ee);
                    
                    try
                        % FIX 2: FORCE OVERRIDE IN MOD FILE
                        % We pass param_name and param_val to explicitly write it 
                        % into the .mod file, ensuring it overrides par_ce
                        create_mod_file_girf_robust(base_code, phipi_val, phiy_fixed, phie_val, param_name, param_val);
                        
                        evalc('dynare Model_girf_robust noclearall nolog nograph;');
                        
                        metrics = compute_girf_metrics_robust(shock_name, shock_size, ...
                            T_burn, H, n_reps, beta_disc, omega_param);
                        
                        results.CE(pp, ii, ee) = metrics.CE;
                        results.LCB(pp, ii, ee) = metrics.LCB_cumul;
                    catch
                    end
                end
            end
            
            % (Optimization logic hidden for brevity - same as before)
            % ... [Keep your existing Find Optimals code here] ...
             % Find optimals for this parameter value
            CE_matrix = squeeze(results.CE(pp, :, :));
            LCB_matrix = squeeze(results.LCB(pp, :, :));
            
            [max_CE_val, max_idx] = max(CE_matrix(:));
            [ii_opt, ee_opt] = ind2sub([n_phipi, n_phie], max_idx);
            results.max_CE(pp) = max_CE_val;
            
            [min_LCB_val, min_idx] = min(LCB_matrix(:));
            results.min_LCB(pp) = min_LCB_val;
            
            % Print progress
            fprintf('  Opt(W): φ_e=%.3f, CE=%.4f%%\n', phie_grid(ee_opt), max_CE_val*100);

        end
        
    catch ME
        copyfile('Parameters_Master_Backup.m', 'Parameters.m');
        delete('Parameters_Master_Backup.m');
        rethrow(ME);
    end
    
    copyfile('Parameters_Master_Backup.m', 'Parameters.m');
    delete('Parameters_Master_Backup.m');
    
    output_file = sprintf('robustness_%s.mat', param_name);
    save(output_file, 'results');
end

function results = run_shock_size_robustness(shock_sizes, shock_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, T_burn, H)
    
    global M_ oo_ 
    
    n_shocks = length(shock_sizes);
    n_phipi = length(phipi_grid);
    n_phie = length(phie_grid);
    
    % Storage
    results = struct();
    results.param_name = 'shock_size';
    results.param_values = shock_sizes;
    results.param_baseline = shock_baseline;
    results.phipi_grid = phipi_grid;
    results.phie_grid = phie_grid;
    results.CE = nan(n_shocks, n_phipi, n_phie);
    results.LCB = nan(n_shocks, n_phipi, n_phie);
    results.optimal_phipi_welfare = nan(n_shocks, 1);
    results.optimal_phie_welfare = nan(n_shocks, 1);
    results.optimal_phipi_LCB = nan(n_shocks, 1);
    results.optimal_phie_LCB = nan(n_shocks, 1);
    results.max_CE = nan(n_shocks, 1);
    results.min_LCB = nan(n_shocks, 1);
    
    % Reset Parameters to baseline for this exercise
    run('Parameters.m');
    run('ComputeSS_with_abatement.m');
    load('par_ce.mat', 'betta', 'omega');
    
    beta_disc = betta;
    omega_param = omega;
    base_code = fileread('Model.mod');
    
    % Loop over shock sizes
    for ss = 1:n_shocks
        shock_size = shock_sizes(ss);
        
        if shock_size == shock_baseline
            fprintf('\n--- Shock = %.1f%% (BASELINE) ---\n', shock_size*100);
        else
            fprintf('\n--- Shock = %.1f%% ---\n', shock_size*100);
        end
        
        % Loop over φ_π and φ_e
        for ii = 1:n_phipi
            phipi_val = phipi_grid(ii);
            for ee = 1:n_phie
                phie_val = phie_grid(ee);
                
                try
                    create_mod_file_girf_robust(base_code, phipi_val, phiy_fixed, phie_val, '', 0);
                    evalc('dynare Model_girf_robust noclearall nolog nograph;');
                    metrics = compute_girf_metrics_robust(shock_name, shock_size, ...
                        T_burn, H, n_reps, beta_disc, omega_param);
                    
                    results.CE(ss, ii, ee) = metrics.CE;
                    results.LCB(ss, ii, ee) = metrics.LCB_cumul;
                catch
                end
            end
        end
        
        % Find optimal
        CE_matrix = squeeze(results.CE(ss, :, :));
        LCB_matrix = squeeze(results.LCB(ss, :, :));
        
        [max_CE_val, max_idx] = max(CE_matrix(:));
        [ii_opt, ee_opt] = ind2sub([n_phipi, n_phie], max_idx);
        results.max_CE(ss) = max_CE_val;
        results.optimal_phipi_welfare(ss) = phipi_grid(ii_opt);
        results.optimal_phie_welfare(ss) = phie_grid(ee_opt);
        
        [min_LCB_val, min_idx] = min(LCB_matrix(:));
        [ii_opt, ee_opt] = ind2sub([n_phipi, n_phie], min_idx);
        results.min_LCB(ss) = min_LCB_val;
        results.optimal_phipi_LCB(ss) = phipi_grid(ii_opt);
        results.optimal_phie_LCB(ss) = phie_grid(ee_opt);
        
        fprintf('  Opt(W): φ_e=%.3f, CE=%.4f%% | Opt(L): φ_e=%.3f, LCB=%.2e\n', ...
                 results.optimal_phie_welfare(ss), results.max_CE(ss)*100, ...
                 results.optimal_phie_LCB(ss), results.min_LCB(ss));
    end
    
    save('robustness_shock_size.mat', 'results');
end

function results = run_no_abatement_robustness(phipi_grid, phiy_fixed, phie_grid, ...
    n_reps, shock_name, shock_size, T_burn, H)

    global M_ oo_ 
    
    n_phipi = length(phipi_grid);
    n_phie = length(phie_grid);
    
    results = struct();
    results.param_name = 'no_abatement';
    results.param_values = [0, 1];
    results.phipi_grid = phipi_grid;
    results.phie_grid = phie_grid;
    results.CE = nan(2, n_phipi, n_phie);
    results.LCB = nan(2, n_phipi, n_phie);
    results.optimal_phipi_welfare = nan(2, 1);
    results.optimal_phie_welfare = nan(2, 1);
    results.optimal_phipi_LCB = nan(2, 1);
    results.optimal_phie_LCB = nan(2, 1);
    results.max_CE = nan(2, 1);
    results.min_LCB = nan(2, 1);
    
    scenarios = {'No Abatement', 'With Abatement (baseline)'};
    
    % Backup Parameters
    copyfile('Parameters.m', 'Parameters_Master_Backup.m');
    
    try
        for ss = 1:2
            fprintf('\n--- %s ---\n', scenarios{ss});
            
            % Robust Update logic for theta1
            file_content = fileread('Parameters_Master_Backup.m'); 
            
            % If No Abatement, set theta1 high, else leave/reset it
            if ss == 1
                % Replace theta1 with high value
                pattern = '(?m)^\s*theta1\s*=\s*[\d\.]+;?';
                new_line = 'theta1 = 1000000.0;'; % Prohibitively high cost
                file_content = regexprep(file_content, pattern, new_line);
            else
                % Use original file content (Implicit reset)
            end
            
            % Write and Run
            fid = fopen('Parameters.m', 'w');
            fprintf(fid, '%s', file_content);
            fclose(fid);
            
            rehash;
            run('Parameters.m');
            
            try
                run('ComputeSS_with_abatement.m');
            catch ME
                fprintf('  ERROR in steady state: %s\n', ME.message);
                continue;
            end
            
            load('par_ce.mat', 'betta', 'omega');
            beta_disc = betta;
            omega_param = omega;
            base_code = fileread('Model.mod');
            
            for ii = 1:n_phipi
                phipi_val = phipi_grid(ii);
                for ee = 1:n_phie
                    phie_val = phie_grid(ee);
                    
                    try
                        create_mod_file_girf_robust(base_code, phipi_val, phiy_fixed, phie_val, '', 0);
                        evalc('dynare Model_girf_robust noclearall nolog nograph;');
                        metrics = compute_girf_metrics_robust(shock_name, shock_size, ...
                            T_burn, H, n_reps, beta_disc, omega_param);
                        
                        results.CE(ss, ii, ee) = metrics.CE;
                        results.LCB(ss, ii, ee) = metrics.LCB_cumul;
                    catch
                    end
                end
            end
            
            % Find optimals
            CE_matrix = squeeze(results.CE(ss, :, :));
            LCB_matrix = squeeze(results.LCB(ss, :, :));
            
            [max_CE_val, max_idx] = max(CE_matrix(:));
            [ii_opt, ee_opt] = ind2sub([n_phipi, n_phie], max_idx);
            results.max_CE(ss) = max_CE_val;
            results.optimal_phipi_welfare(ss) = phipi_grid(ii_opt);
            results.optimal_phie_welfare(ss) = phie_grid(ee_opt);
            
            [min_LCB_val, min_idx] = min(LCB_matrix(:));
            [ii_opt, ee_opt] = ind2sub([n_phipi, n_phie], min_idx);
            results.min_LCB(ss) = min_LCB_val;
            results.optimal_phipi_LCB(ss) = phipi_grid(ii_opt);
            results.optimal_phie_LCB(ss) = phie_grid(ee_opt);
            
            fprintf('  Opt(W): φ_e=%.3f, CE=%.4f%% | Opt(L): φ_e=%.3f, LCB=%.2e\n', ...
                 results.optimal_phie_welfare(ss), results.max_CE(ss)*100, ...
                 results.optimal_phie_LCB(ss), results.min_LCB(ss));
        end
        
    catch ME
        copyfile('Parameters_Master_Backup.m', 'Parameters.m');
        delete('Parameters_Master_Backup.m');
        rethrow(ME);
    end
    
    copyfile('Parameters_Master_Backup.m', 'Parameters.m');
    delete('Parameters_Master_Backup.m');
    save('robustness_no_abatement.mat', 'results');
end

function create_mod_file_girf_robust(base_code, phipi_val, phiy_val, phie_val, param_name, param_val)
    new_code = base_code;
    
    % 1. DEFINE NEW PARAMETER BLOCK
    % Explicitly define the policy params AND the robustness param
    params_block = [...
        sprintf('phipi = %.8f;', phipi_val) char(10) ...
        sprintf('phiy  = %.8f;', phiy_val)  char(10) ...
        sprintf('phie  = %.8f;', phie_val)  char(10)];
    
    if ~isempty(param_name)
        params_block = [params_block sprintf('%s = %.8f;', param_name, param_val) char(10)];
    end
    
    % 2. ADD DIAGNOSTIC PRINT (To confirm it updates in the command window)
    if ~isempty(param_name)
        params_block = [params_block sprintf('disp([''DYNARE CHECK: %s is set to '' num2str(%s)]);', param_name, param_name) char(10)];
    end
    
    % 3. THE FIX: DELETE THE DANGEROUS LOOP
    % We remove 'load par_ce;' and the loop that follows it.
    % We assume the loop looks like: "for jj=1:length(M_.param_names)... end"
    
    % First, inject our params at the top (or replace load par_ce if found)
    if contains(new_code, 'load par_ce;')
        % Replace 'load par_ce;' with our explicit params + load par_ce (order matters)
        % We put 'load par_ce;' FIRST, then our overrides SECOND so we win.
        new_code = regexprep(new_code, 'load par_ce;', ['load par_ce;' char(10) params_block]);
    else
        new_code = [params_block char(10) new_code];
    end
    
    % NOW, COMMENT OUT THE LOOP so it cannot overwrite us
    % This regex looks for the specific loop structure and comments it out
    loop_pattern = 'for\s+jj\s*=\s*1\s*:\s*length\(M_\.param_names\).*?end';
    new_code = regexprep(new_code, loop_pattern, '% LOOP REMOVED BY ROBUSTNESS SCRIPT');
    
    % 4. ENSURE STOCH_SIMUL SETTINGS
    % Remove existing stoch_simul
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', '');
    % Add correct stoch_simul
    new_code = [new_code char(10) 'stoch_simul(order=2, pruning, irf=0, periods=0, nograph);'];
    
    % 5. WRITE FILE
    fid = fopen('Model_girf_robust.mod', 'w');
    fprintf(fid, '%s', new_code);
    fclose(fid);
end


function y_simul = simulate_pruned_2nd_robust(dr, M_, shocks, T)
    n_endo = M_.endo_nbr;
    ys = dr.ys;
    nstatic = M_.nstatic;
    nspred = M_.nspred;
    order_var = dr.order_var;
    
    ghx = dr.ghx;
    ghu = dr.ghu;
    ghxx = dr.ghxx;
    ghuu = dr.ghuu;
    ghxu = dr.ghxu;
    ghs2 = dr.ghs2;
    
    y_simul = zeros(n_endo, T);
    x1 = zeros(nspred, 1);
    x2 = zeros(nspred, 1);
    
    for t = 1:T
        u = shocks(:, t);
        
        x1x1 = kron(x1, x1);
        uu = kron(u, u);
        x1u = kron(x1, u);
        
        y1 = ghx * x1 + ghu * u;
        y2 = 0.5 * ghxx * x1x1 + 0.5 * ghuu * uu + ghxu * x1u + 0.5 * ghs2;
        y_dev = y1 + y2;
        
        y_full = zeros(n_endo, 1);
        y_full(order_var) = y_dev;
        y_simul(:, t) = ys + y_full;
        
        x1_new = ghx(nstatic+1:nstatic+nspred, :) * x1 + ghu(nstatic+1:nstatic+nspred, :) * u;
        x2_new = ghx(nstatic+1:nstatic+nspred, :) * x2 + ...
                 0.5 * ghxx(nstatic+1:nstatic+nspred, :) * x1x1 + ...
                 0.5 * ghuu(nstatic+1:nstatic+nspred, :) * uu + ...
                 ghxu(nstatic+1:nstatic+nspred, :) * x1u + ...
                 0.5 * ghs2(nstatic+1:nstatic+nspred);
        x1 = x1_new;
        x2 = x2_new;
    end
end

function print_summary_table(all_results)
    fprintf('\n==========================================================\n');
    fprintf('  SUMMARY: OPTIMAL (φ_π, φ_e)\n');
    fprintf('==========================================================\n');
    
    fields = fieldnames(all_results);
    for k = 1:numel(fields)
        fname = fields{k};
        r = all_results.(fname);
        fprintf('\n-- %s --\n', fname);
        for pp = 1:length(r.param_values)
            fprintf('Val: %g | Opt(W): φ_e=%.3f, CE=%.4f%% | Opt(L): φ_e=%.3f, LCB=%.2e\n', ...
                r.param_values(pp), r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
    end
end

function generate_latex_table(all_results, phipi_grid, phiy_fixed, phie_grid, n_reps)
    fid = fopen('Robustness_Tables.tex', 'w');
    fprintf(fid, '\\begin{table}[htbp]\\centering\n');
    fprintf(fid, '\\caption{Robustness of Optimal Taylor Rule Parameters}\n');
    fprintf(fid, '\\label{tab:robustness}\n');
    fprintf(fid, '\\begin{threeparttable}\\footnotesize\n');
    fprintf(fid, '\\begin{tabular}{lcccccc}\\toprule\n');
    fprintf(fid, '& \\multicolumn{3}{c}{Max Welfare} & \\multicolumn{3}{c}{Min $L_{CB}$} \\\\ \\cmidrule(lr){2-4} \\cmidrule(lr){5-7}\n');
    fprintf(fid, 'Parameter & $\\phi_\\pi^*$ & $\\phi_e^*$ & CE (\\%%) & $\\phi_\\pi^*$ & $\\phi_e^*$ & $L_{CB}$ \\\\ \\midrule\n');
    
    % Loop through structures to print rows...
    fields = {'sig', 'Risk Aversion ($\\sigma$)', '%.0f';
              'ies', 'IES ($\\psi$)', '%.1f';
              'shock_size', 'Carbon Tax Shock Size', '%.1f\\%%';
              'rhoc', 'Habit Persistence ($\\rho_c$)', '%.1f'};
              
    for f = 1:size(fields, 1)
        fname = fields{f,1};
        if isfield(all_results, fname)
            r = all_results.(fname);
            fprintf(fid, '\\multicolumn{7}{l}{\\textit{%s}} \\\\\n', fields{f,2});
            fmt = fields{f,3};
            for pp = 1:length(r.param_values)
                if strcmp(fname, 'shock_size')
                    label = sprintf(fmt, r.param_values(pp)*100); % Handle % conversion
                else
                    label = sprintf(fmt, r.param_values(pp));
                end
                
                if r.param_values(pp) == r.param_baseline
                    label = [label ' (base)'];
                end
                
                fprintf(fid, '\\quad %s & %.2f & %.3f & %.3f & %.2f & %.3f & %.2e \\\\\n', ...
                    label, r.optimal_phipi_welfare(pp), r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                    r.optimal_phipi_LCB(pp), r.optimal_phie_LCB(pp), r.min_LCB(pp));
            end
            fprintf(fid, '\\addlinespace\n');
        end
    end
    
    if isfield(all_results, 'no_abatement')
         r = all_results.no_abatement;
         fprintf(fid, '\\multicolumn{7}{l}{\\textit{Abatement Technology}} \\\\\n');
         fprintf(fid, '\\quad No Abatement & %.2f & %.3f & %.3f & %.2f & %.3f & %.2e \\\\\n', ...
            r.optimal_phipi_welfare(1), r.optimal_phie_welfare(1), r.max_CE(1)*100, ...
            r.optimal_phipi_LCB(1), r.optimal_phie_LCB(1), r.min_LCB(1));
         fprintf(fid, '\\quad With Abatement & %.2f & %.3f & %.3f & %.2f & %.3f & %.2e \\\\\n', ...
            r.optimal_phipi_welfare(2), r.optimal_phie_welfare(2), r.max_CE(2)*100, ...
            r.optimal_phipi_LCB(2), r.optimal_phie_LCB(2), r.min_LCB(2));
    end

    fprintf(fid, '\\bottomrule\\end{tabular}\n');
    fprintf(fid, '\\begin{tablenotes}\\footnotesize\n');
    fprintf(fid, '\\item \\textit{Notes:} Grid $\\phi_\\pi \\in \\{%.2f, %.2f\\}$, $\\phi_e \\in [%.2f, %.2f]$, $\\phi_y = %.2f$. %d reps.\n', ...
        phipi_grid(1), phipi_grid(end), min(phie_grid), max(phie_grid), phiy_fixed, n_reps);
    fprintf(fid, '\\end{tablenotes}\\end{threeparttable}\\end{table}\n');
    fclose(fid);
end