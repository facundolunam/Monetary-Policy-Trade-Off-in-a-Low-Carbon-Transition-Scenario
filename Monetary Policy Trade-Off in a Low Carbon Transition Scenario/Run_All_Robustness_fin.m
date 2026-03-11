%% ========================================================================
%  ROBUSTNESS ANALYSIS: OPTIMAL φ_e ACROSS PARAMETER SPECIFICATIONS
%  ========================================================================
function Run_All_Robustness_fin(n_reps_in)

%% Settings
if nargin < 1 || isempty(n_reps_in)
    n_reps = 1000;
else
    n_reps = n_reps_in;
end

% Grid for φ_π
phipi_grid = [1.1, 1.5];
% Fixed φ_y
phiy_fixed = 0.125;
% φ_e grid
phie_grid = [ 0, 0.025, 0.05, 0.075, 0.10, 0.15, 0.20, 0.25]; 

% Shock settings
shock_name = 'eps_tau';
shock_size = 0.01;

% GIRF settings
T_burn = 200;
H = 40;

fprintf('========================================================================\n');
fprintf('  ROBUSTNESS ANALYSIS: OPTIMAL φ_e\n');
fprintf('========================================================================\n');
fprintf('  Replications: %d | Shock: %s (%.1f%%)\n\n', n_reps, shock_name, shock_size*100);

%% Initialize storage
all_results = struct();

%% 1. RISK AVERSION (sig)
fprintf('--- 1. RISK AVERSION (sig) ---\n');
param_name = 'sig'; 
param_values = [5, 10, 15, 20];
param_baseline = 10;
all_results.sig = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% 2. IES (ies)
fprintf('\n--- 2. IES (ies) ---\n');
param_name = 'ies';
param_values = [0.5, 1.5, 2.0];
param_baseline = 1.5;
all_results.ies = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% 3. SHOCK SIZE
fprintf('\n--- 3. SHOCK SIZE ---\n');
param_values = [0.005, 0.01, 0.02, 0.05];
param_baseline = 0.01;
all_results.shock_size = run_shock_size_robustness(param_values, param_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, T_burn, H);

%% 4. HABIT PERSISTENCE (rhoc)
fprintf('\n--- 4. HABIT PERSISTENCE (rhoc) ---\n');
param_name = 'rhoc';
param_values = [0, 0.35, 0.7, 0.8];
param_baseline = 0.7; 
all_results.rhoc = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% 5. NO ABATEMENT
fprintf('\n--- 5. NO ABATEMENT ---\n');
all_results.no_abatement = run_no_abatement_robustness(...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% SAVE & PRINT
save('robustness_all_results.mat', 'all_results', 'phipi_grid', 'phiy_fixed', ...
    'phie_grid', 'n_reps', 'shock_name', 'shock_size');
fprintf('\nAll results saved to robustness_all_results.mat\n');

print_summary_table(all_results);
generate_latex_table(all_results, phipi_grid, phiy_fixed, phie_grid, n_reps);

fprintf('\nROBUSTNESS ANALYSIS COMPLETE.\n');
end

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
    
    % Backup Parameters
    copyfile('Parameters.m', 'Parameters_Master_Backup.m');
    
    try
        for pp = 1:n_params
            param_val = param_values(pp);
            fprintf('  >> Setting %s = %.2f... ', param_name, param_val);
            
            % 1. UPDATE PARAMETERS.M (Required for Steady State)
            file_content = fileread('Parameters_Master_Backup.m');
            
            % Robust Pattern: Matches "sig=10;" or "sig = 10;"
            pattern = ['(?m)^\s*' param_name '\s*=.*?;'];
            new_line = sprintf('%s = %.8f;', param_name, param_val);
            
            if isempty(regexp(file_content, pattern, 'once'))
                error('Parameter "%s" not found in Parameters.m', param_name);
            end
            
            file_content = regexprep(file_content, pattern, new_line);
            
            fid = fopen('Parameters.m', 'w');
            fprintf(fid, '%s', file_content);
            fclose(fid);
            
            % 2. COMPUTE STEADY STATE
            rehash; clear Parameters; 
            run('Parameters.m'); 
            try
                run('ComputeSS_with_abatement.m');
            catch
                fprintf('SS Failed. Skipping.\n');
                continue;
            end
            
            % 3. LOAD WEIGHTS
            load('par_ce.mat', 'betta', 'omega');
            beta_disc = betta; omega_param = omega;
            base_code = fileread('Model.mod');
            
            % 4. RUN GRID
            for ii = 1:n_phipi
                for ee = 1:n_phie
                    try
                        % NUCLEAR OPTION: Create Mod file with forced params
                        create_mod_file_girf_robust(base_code, phipi_grid(ii), phiy_fixed, phie_grid(ee), param_name, param_val);
                        
                        evalc('dynare Model_girf_robust noclearall nolog nograph;');
                        
                        metrics = compute_girf_metrics_robust(shock_name, shock_size, ...
                            T_burn, H, n_reps, beta_disc, omega_param);
                        
                        results.CE(pp, ii, ee) = metrics.CE;
                        results.LCB(pp, ii, ee) = metrics.LCB_cumul;
                    catch
                    end
                end
            end
            
            % Find Optimal
            CE_mat = squeeze(results.CE(pp, :, :));
            LCB_mat = squeeze(results.LCB(pp, :, :));
            results.max_CE(pp) = max(CE_mat(:));
            results.min_LCB(pp) = min(LCB_mat(:));
            
            fprintf('Best CE: %.4f%%\n', results.max_CE(pp)*100);
        end
    catch ME
        copyfile('Parameters_Master_Backup.m', 'Parameters.m');
        rethrow(ME);
    end
    
    % Restore backup
    copyfile('Parameters_Master_Backup.m', 'Parameters.m');
    delete('Parameters_Master_Backup.m');
end

function results = run_shock_size_robustness(shock_sizes, shock_baseline, ...
    phipi_grid, phiy_fixed, phie_grid, n_reps, shock_name, T_burn, H)
    
    results = struct();
    results.param_name = 'shock_size';
    results.param_values = shock_sizes;
    results.param_baseline = shock_baseline;
    
    % Reset Parameters
    run('Parameters.m'); run('ComputeSS_with_abatement.m');
    load('par_ce.mat', 'betta', 'omega');
    base_code = fileread('Model.mod');
    
    n_shocks = length(shock_sizes);
    n_phipi = length(phipi_grid);
    n_phie = length(phie_grid);
    
    results.CE = nan(n_shocks, n_phipi, n_phie);
    results.LCB = nan(n_shocks, n_phipi, n_phie);
    results.max_CE = nan(n_shocks, 1);
    results.min_LCB = nan(n_shocks, 1);
    results.optimal_phipi_welfare = nan(n_shocks, 1);
    results.optimal_phie_welfare = nan(n_shocks, 1);
    results.optimal_phipi_LCB = nan(n_shocks, 1);
    results.optimal_phie_LCB = nan(n_shocks, 1);
    
    for ss = 1:n_shocks
        sz = shock_sizes(ss);
        fprintf('  >> Shock Size: %.1f%%... ', sz*100);
        
        for ii = 1:n_phipi
            for ee = 1:n_phie
                try
                    create_mod_file_girf_robust(base_code, phipi_grid(ii), phiy_fixed, phie_grid(ee), '', 0);
                    evalc('dynare Model_girf_robust noclearall nolog nograph;');
                    metrics = compute_girf_metrics_robust(shock_name, sz, T_burn, H, n_reps, betta, omega);
                    results.CE(ss, ii, ee) = metrics.CE;
                    results.LCB(ss, ii, ee) = metrics.LCB_cumul;
                catch
                end
            end
        end
        
        % Optimal
        CE_mat = squeeze(results.CE(ss,:,:));
        LCB_mat = squeeze(results.LCB(ss,:,:));
        [max_CE, idx] = max(CE_mat(:));
        [r, c] = ind2sub(size(CE_mat), idx);
        results.max_CE(ss) = max_CE;
        results.optimal_phipi_welfare(ss) = phipi_grid(r);
        results.optimal_phie_welfare(ss) = phie_grid(c);
        
        [min_LCB, idx] = min(LCB_mat(:));
        [r, c] = ind2sub(size(LCB_mat), idx);
        results.min_LCB(ss) = min_LCB;
        results.optimal_phipi_LCB(ss) = phipi_grid(r);
        results.optimal_phie_LCB(ss) = phie_grid(c);
        
        fprintf('Best CE: %.4f%%\n', max_CE*100);
    end
end

function results = run_no_abatement_robustness(phipi_grid, phiy_fixed, phie_grid, ...
    n_reps, shock_name, shock_size, T_burn, H)
    
    results = struct();
    results.param_name = 'no_abatement';
    scenarios = {'No Abatement', 'With Abatement'};
    
    n_phipi = length(phipi_grid);
    n_phie = length(phie_grid);
    results.CE = nan(2, n_phipi, n_phie);
    results.LCB = nan(2, n_phipi, n_phie);
    results.max_CE = nan(2, 1);
    results.min_LCB = nan(2, 1);
    results.optimal_phipi_welfare = nan(2, 1);
    results.optimal_phie_welfare = nan(2, 1);
    results.optimal_phipi_LCB = nan(2, 1);
    results.optimal_phie_LCB = nan(2, 1);

    copyfile('Parameters.m', 'Parameters_Master_Backup.m');
    
    try
        for ss = 1:2
            fprintf('  >> %s... ', scenarios{ss});
            
            % Update Parameters.m
            file_content = fileread('Parameters_Master_Backup.m');
            if ss == 1
                % High cost for No Abatement
                file_content = regexprep(file_content, '(?m)^\s*theta1\s*=.*?;', 'theta1 = 1000000.0;');
            end
            fid = fopen('Parameters.m', 'w'); fprintf(fid, '%s', file_content); fclose(fid);
            
            rehash; run('Parameters.m');
            try, run('ComputeSS_with_abatement.m'); catch, continue; end
            load('par_ce.mat', 'betta', 'omega');
            base_code = fileread('Model.mod');
            
            for ii = 1:n_phipi
                for ee = 1:n_phie
                    try
                        create_mod_file_girf_robust(base_code, phipi_grid(ii), phiy_fixed, phie_grid(ee), '', 0);
                        evalc('dynare Model_girf_robust noclearall nolog nograph;');
                        metrics = compute_girf_metrics_robust(shock_name, shock_size, T_burn, H, n_reps, betta, omega);
                        results.CE(ss, ii, ee) = metrics.CE;
                        results.LCB(ss, ii, ee) = metrics.LCB_cumul;
                    catch
                    end
                end
            end
            
             % Optimal
            CE_mat = squeeze(results.CE(ss,:,:));
            LCB_mat = squeeze(results.LCB(ss,:,:));
            [max_CE, idx] = max(CE_mat(:));
            [r, c] = ind2sub(size(CE_mat), idx);
            results.max_CE(ss) = max_CE;
            results.optimal_phipi_welfare(ss) = phipi_grid(r);
            results.optimal_phie_welfare(ss) = phie_grid(c);
            
            [min_LCB, idx] = min(LCB_mat(:));
            [r, c] = ind2sub(size(LCB_mat), idx);
            results.min_LCB(ss) = min_LCB;
            results.optimal_phipi_LCB(ss) = phipi_grid(r);
            results.optimal_phie_LCB(ss) = phie_grid(c);
            
            fprintf('Best CE: %.4f%%\n', max_CE*100);
        end
    catch ME
        copyfile('Parameters_Master_Backup.m', 'Parameters.m');
        rethrow(ME);
    end
    
    copyfile('Parameters_Master_Backup.m', 'Parameters.m');
    delete('Parameters_Master_Backup.m');
end

% =========================================================================
%  THE NUCLEAR OPTION: FORCE PARAMETERS BY SIDE-LOADING MAT FILE
% =========================================================================
function create_mod_file_girf_robust(base_code, phipi_val, phiy_val, phie_val, param_name, param_val)
    
    % 1. Create a structure with the values we want to FORCE
    P = struct();
    P.phipi = phipi_val;
    P.phiy  = phiy_val;
    P.phie  = phie_val;
    
    % Add the robustness parameter (e.g., sig = 20) if provided
    if ~isempty(param_name)
        P.(param_name) = param_val;
    end
    
    % 2. Save these to a temporary MAT file
    save('par_robust.mat', '-struct', 'P');
    
    % 3. Modify the .mod file code
    new_code = base_code;
    
    % 4. AGGRESSIVELY DELETE EXISTING LOOPS/LOADS
    % Remove 'load par_ce;' 
    new_code = regexprep(new_code, 'load par_ce;', '');
    % Remove the loop that reloads parameters (e.g. for jj=1:length...)
    new_code = regexprep(new_code, '(?s)for\s+jj\s*=\s*1\s*:\s*length\(M_\.param_names\).*?end', '');
    
    % 5. CREATE NEW LOADER BLOCK
    % We load par_ce (baseline) first, then par_robust (overrides)
    loader_block = [...
        'load par_ce;' char(10) ...
        'load par_robust;' char(10) ...
        'set_param_value(''phipi'', phipi);' char(10) ...
        'set_param_value(''phiy'',  phiy);'  char(10) ...
        'set_param_value(''phie'',  phie);'  char(10)];
    
    if ~isempty(param_name)
        loader_block = [loader_block sprintf('set_param_value(''%s'', %s);', param_name, param_name) char(10)];
    end
    
    % Prepend this block to the mod file
    new_code = [loader_block char(10) new_code];
    
    % 6. Ensure correct Stoch Simul
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', '');
    new_code = [new_code char(10) 'stoch_simul(order=2, pruning, irf=0, periods=0, nograph);'];
    
    % Write file
    fid = fopen('Model_girf_robust.mod', 'w');
    fprintf(fid, '%s', new_code);
    fclose(fid);
end

% (Keep your print_summary_table and generate_latex_table functions here...)
function print_summary_table(all_results)
    fprintf('\n==========================================================\n');
    fprintf('  SUMMARY: OPTIMAL (φ_π, φ_e)\n');
    fprintf('==========================================================\n');
    
    fields = fieldnames(all_results);
    for k = 1:numel(fields)
        fname = fields{k};
        r = all_results.(fname);
        if isfield(r, 'param_values')
            fprintf('\n-- %s --\n', fname);
            for pp = 1:length(r.param_values)
                fprintf('Val: %g | Opt(W): φ_e=%.3f, CE=%.4f%% | Opt(L): φ_e=%.3f, LCB=%.2e\n', ...
                    r.param_values(pp), r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                    r.optimal_phie_LCB(pp), r.min_LCB(pp));
            end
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
                    label = sprintf(fmt, r.param_values(pp)*100); 
                else
                    label = sprintf(fmt, r.param_values(pp));
                end
                
                % Highlight baseline
                if abs(r.param_values(pp) - r.param_baseline) < 1e-6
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