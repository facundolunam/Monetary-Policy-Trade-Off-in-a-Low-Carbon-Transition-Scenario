%% ========================================================================
%  ROBUSTNESS ANALYSIS: OPTIMAL φ_e ACROSS PARAMETER SPECIFICATIONS
%  ========================================================================
%  
%  Strategy: Fix (φ_π, φ_y) at baseline optimal values, vary only φ_e
%  This reduces grid from 810 points to 9 points per exercise (~90x faster)
%  
%  Robustness dimensions:
%    1. Risk aversion (σ): 5, 10, 15, 20
%    2. IES (ψ): 0.5, 1.0, 1.5, 2.0
%    3. Shock size: 0.5%, 1%, 2%, 5%
%    4. Habit persistence (ρ_c): 0, 0.3, 0.6, 0.8
%  
%  USAGE:
%    Run_All_Robustness          % Run all robustness exercises
%    Run_All_Robustness(1000)    % With 1000 replications (faster)
%  
%  OUTPUT:
%    - robustness_sig.mat, robustness_ies.mat, etc.
%    - Robustness_Tables.tex (LaTeX tables)
%    - Console summary tables
%  ========================================================================

function Run_All_Robustness_Full(n_reps_in)

%% Settings
if nargin < 1 || isempty(n_reps_in)
    n_reps = 2000;
else
    n_reps = n_reps_in;
end

% Fixed parameters (baseline optimal)
phipi_fixed = 1.5;
phiy_fixed = 0.15;

% φ_e grid (focused on region of interest)
phie_grid = [-0.10, -0.05, 0, 0.025, 0.05, 0.075, 0.10, 0.125, 0.15];

% Shock settings
shock_name = 'eps_tau';
shock_size = 0.01;

% GIRF settings
T_burn = 50;
H = 40;

fprintf('========================================================================\n');
fprintf('  ROBUSTNESS ANALYSIS: OPTIMAL φ_e\n');
fprintf('========================================================================\n\n');
fprintf('Settings:\n');
fprintf('  Fixed: φ_π = %.2f, φ_y = %.2f\n', phipi_fixed, phiy_fixed);
fprintf('  φ_e grid: [%.2f : %.2f] (%d points)\n', min(phie_grid), max(phie_grid), length(phie_grid));
fprintf('  Replications: %d\n', n_reps);
fprintf('  Shock: %s, size = %.1f%%\n\n', shock_name, shock_size*100);

%% Initialize storage for all results
all_results = struct();

%% ========================================================================
%  1. RISK AVERSION (σ)
%  ========================================================================
fprintf('\n');
fprintf('========================================\n');
fprintf('  1. RISK AVERSION (σ)\n');
fprintf('========================================\n');

param_name = 'sig';
param_values = [5, 10, 15, 20];
param_baseline = 10;

all_results.sig = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_fixed, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% ========================================================================
%  2. IES (ψ)
%  ========================================================================
fprintf('\n');
fprintf('========================================\n');
fprintf('  2. IES (ψ)\n');
fprintf('========================================\n');

param_name = 'ies';
param_values = [0.5, 1.0, 1.5, 2.0];
param_baseline = 1.5;

all_results.ies = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_fixed, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% ========================================================================
%  3. SHOCK SIZE
%  ========================================================================
fprintf('\n');
fprintf('========================================\n');
fprintf('  3. SHOCK SIZE\n');
fprintf('========================================\n');

param_name = 'shock_size';
param_values = [0.005, 0.01, 0.02, 0.05];
param_baseline = 0.01;

all_results.shock_size = run_shock_size_robustness(param_values, param_baseline, ...
    phipi_fixed, phiy_fixed, phie_grid, n_reps, shock_name, T_burn, H);

%% ========================================================================
%  4. HABIT PERSISTENCE (ρ_c)
%  ========================================================================
fprintf('\n');
fprintf('========================================\n');
fprintf('  4. HABIT PERSISTENCE (ρ_c)\n');
fprintf('========================================\n');

param_name = 'rhoc';
param_values = [0, 0.3, 0.7, 0.8];
param_baseline = 0.7;  % Adjust to your baseline

all_results.rhoc = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_fixed, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% ========================================================================
%  5. NO ABATEMENT SCENARIO
%  ========================================================================
fprintf('\n');
fprintf('========================================\n');
fprintf('  5. NO ABATEMENT (ab = 0)\n');
fprintf('========================================\n');

all_results.no_abatement = run_no_abatement_robustness(...
    phipi_fixed, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H);

%% ========================================================================
%  SAVE ALL RESULTS
%  ========================================================================
save('robustness_all_results.mat', 'all_results', 'phipi_fixed', 'phiy_fixed', ...
    'phie_grid', 'n_reps', 'shock_name', 'shock_size');
fprintf('\nAll results saved to robustness_all_results.mat\n');

%% ========================================================================
%  GENERATE SUMMARY TABLE
%  ========================================================================
print_summary_table(all_results, phie_grid);

%% ========================================================================
%  GENERATE LATEX TABLE
%  ========================================================================
generate_latex_table(all_results, phipi_fixed, phiy_fixed, n_reps);

fprintf('\n========================================================================\n');
fprintf('  ROBUSTNESS ANALYSIS COMPLETE\n');
fprintf('========================================================================\n');

end  % End main function


%% ========================================================================
%  HELPER FUNCTIONS
%  ========================================================================

function results = run_robustness_exercise(param_name, param_values, param_baseline, ...
    phipi_fixed, phiy_fixed, phie_grid, n_reps, shock_name, shock_size, T_burn, H)
% Run robustness for a single parameter

    global M_ oo_ options_
    
    n_params = length(param_values);
    n_phie = length(phie_grid);
    
    % Storage
    results = struct();
    results.param_name = param_name;
    results.param_values = param_values;
    results.param_baseline = param_baseline;
    results.phie_grid = phie_grid;
    results.CE = nan(n_params, n_phie);
    results.LCB = nan(n_params, n_phie);
    results.e_cumul = nan(n_params, n_phie);
    results.optimal_phie_welfare = nan(n_params, 1);
    results.optimal_phie_LCB = nan(n_params, 1);
    results.max_CE = nan(n_params, 1);
    results.min_LCB = nan(n_params, 1);
    
    % Loop over parameter values
    for pp = 1:n_params
        param_val = param_values(pp);
        is_baseline = (param_val == param_baseline);
        
        if is_baseline
            fprintf('\n--- %s = %.2f (BASELINE) ---\n', param_name, param_val);
        else
            fprintf('\n--- %s = %.2f ---\n', param_name, param_val);
        end
        
        % Reload parameters and update
        run('Parameters.m');
        eval([param_name ' = ' num2str(param_val) ';']);
        
        % Recompute steady state with new parameter
        try
            run('ComputeSS_with_abatement.m');
        catch ME
            fprintf('  ERROR in steady state: %s\n', ME.message);
            continue;
        end
        
        % Get beta and omega for welfare calculation
        beta_disc = betta;
        omega_param = omega;
        
        % Read base model
        base_code = fileread('Model.mod');
        
        % Loop over φ_e
        for ee = 1:n_phie
            phie_val = phie_grid(ee);
            fprintf('  φ_e = %+.3f: ', phie_val);
            
            try
                % Create mod file with current parameters
                create_mod_file_girf_robust(base_code, phipi_fixed, phiy_fixed, phie_val, ...
                    param_name, param_val);
                
                % Run Dynare
                evalc('dynare Model_girf_robust noclearall nolog nograph;');
                
                % Compute GIRF metrics
                metrics = compute_girf_metrics_robust(shock_name, shock_size, ...
                    T_burn, H, n_reps, beta_disc, omega_param);
                
                results.CE(pp, ee) = metrics.CE;
                results.LCB(pp, ee) = metrics.LCB_cumul;
                results.e_cumul(pp, ee) = metrics.e_cumul;
                
                fprintf('CE=%+.4f%%, LCB=%.2e, e=%.3f\n', ...
                    metrics.CE*100, metrics.LCB_cumul, metrics.e_cumul);
                
            catch ME
                fprintf('FAILED - %s\n', ME.message);
            end
        end
        
        % Find optimal φ_e
        valid_idx = find(~isnan(results.CE(pp, :)));
        if ~isempty(valid_idx)
            [results.max_CE(pp), idx] = max(results.CE(pp, valid_idx));
            results.optimal_phie_welfare(pp) = phie_grid(valid_idx(idx));
            
            [results.min_LCB(pp), idx] = min(results.LCB(pp, valid_idx));
            results.optimal_phie_LCB(pp) = phie_grid(valid_idx(idx));
        end
    end
    
    % Save individual results
    output_file = sprintf('robustness_%s.mat', param_name);
    save(output_file, 'results');
    fprintf('\nResults saved to %s\n', output_file);
    
end


function results = run_shock_size_robustness(shock_sizes, shock_baseline, ...
    phipi_fixed, phiy_fixed, phie_grid, n_reps, shock_name, T_burn, H)
% Special function for shock size robustness (doesn't change parameters)

    global M_ oo_ options_
    
    n_shocks = length(shock_sizes);
    n_phie = length(phie_grid);
    
    % Storage
    results = struct();
    results.param_name = 'shock_size';
    results.param_values = shock_sizes;
    results.param_baseline = shock_baseline;
    results.phie_grid = phie_grid;
    results.CE = nan(n_shocks, n_phie);
    results.LCB = nan(n_shocks, n_phie);
    results.e_cumul = nan(n_shocks, n_phie);
    results.optimal_phie_welfare = nan(n_shocks, 1);
    results.optimal_phie_LCB = nan(n_shocks, 1);
    results.max_CE = nan(n_shocks, 1);
    results.min_LCB = nan(n_shocks, 1);
    
    % Load baseline parameters (once)
    run('Parameters.m');
    run('ComputeSS_with_abatement.m');
    
    beta_disc = betta;
    omega_param = omega;
    
    base_code = fileread('Model.mod');
    
    % Loop over shock sizes
    for ss = 1:n_shocks
        shock_size = shock_sizes(ss);
        is_baseline = (shock_size == shock_baseline);
        
        if is_baseline
            fprintf('\n--- Shock = %.1f%% (BASELINE) ---\n', shock_size*100);
        else
            fprintf('\n--- Shock = %.1f%% ---\n', shock_size*100);
        end
        
        % Loop over φ_e
        for ee = 1:n_phie
            phie_val = phie_grid(ee);
            fprintf('  φ_e = %+.3f: ', phie_val);
            
            try
                % Create mod file
                create_mod_file_girf_robust(base_code, phipi_fixed, phiy_fixed, phie_val, '', 0);
                
                % Run Dynare
                evalc('dynare Model_girf_robust noclearall nolog nograph;');
                
                % Compute GIRF with this shock size
                metrics = compute_girf_metrics_robust(shock_name, shock_size, ...
                    T_burn, H, n_reps, beta_disc, omega_param);
                
                results.CE(ss, ee) = metrics.CE;
                results.LCB(ss, ee) = metrics.LCB_cumul;
                results.e_cumul(ss, ee) = metrics.e_cumul;
                
                fprintf('CE=%+.4f%%, LCB=%.2e, e=%.3f\n', ...
                    metrics.CE*100, metrics.LCB_cumul, metrics.e_cumul);
                
            catch ME
                fprintf('FAILED - %s\n', ME.message);
            end
        end
        
        % Find optimal φ_e
        valid_idx = find(~isnan(results.CE(ss, :)));
        if ~isempty(valid_idx)
            [results.max_CE(ss), idx] = max(results.CE(ss, valid_idx));
            results.optimal_phie_welfare(ss) = phie_grid(valid_idx(idx));
            
            [results.min_LCB(ss), idx] = min(results.LCB(ss, valid_idx));
            results.optimal_phie_LCB(ss) = phie_grid(valid_idx(idx));
        end
    end
    
    % Save results
    save('robustness_shock_size.mat', 'results');
    fprintf('\nResults saved to robustness_shock_size.mat\n');
    
end


function results = run_no_abatement_robustness(phipi_fixed, phiy_fixed, phie_grid, ...
    n_reps, shock_name, shock_size, T_burn, H)
% Run robustness for no-abatement scenario (ab = 0)
% This requires a modified model or setting abatement parameters to disable it

    global M_ oo_ options_
    
    n_phie = length(phie_grid);
    
    % Storage
    results = struct();
    results.param_name = 'no_abatement';
    results.param_values = [0, 1];  % 0 = no abatement, 1 = with abatement (baseline)
    results.param_baseline = 1;
    results.phie_grid = phie_grid;
    results.CE = nan(2, n_phie);
    results.LCB = nan(2, n_phie);
    results.e_cumul = nan(2, n_phie);
    results.optimal_phie_welfare = nan(2, 1);
    results.optimal_phie_LCB = nan(2, 1);
    results.max_CE = nan(2, 1);
    results.min_LCB = nan(2, 1);
    
    scenarios = {'No Abatement', 'With Abatement (baseline)'};
    
    for ss = 1:2
        fprintf('\n--- %s ---\n', scenarios{ss});
        
        % Load parameters
        run('Parameters.m');
        
        if ss == 1
            % No abatement: Set theta1 very high so abatement is too costly
            % Or set theta2 very high so marginal cost explodes
            % Alternative: Create a separate Model_no_abatement.mod
            theta1_original = theta1;
            theta1 = 1e6;  % Make abatement prohibitively expensive
        end
        
        % Recompute steady state
        try
            run('ComputeSS_with_abatement.m');
        catch ME
            fprintf('  ERROR in steady state: %s\n', ME.message);
            if ss == 1
                theta1 = theta1_original;
            end
            continue;
        end
        
        beta_disc = betta;
        omega_param = omega;
        
        % Read base model
        base_code = fileread('Model.mod');
        
        % Loop over φ_e
        for ee = 1:n_phie
            phie_val = phie_grid(ee);
            fprintf('  φ_e = %+.3f: ', phie_val);
            
            try
                % Create mod file with abatement parameter override
                if ss == 1
                    create_mod_file_girf_no_abatement(base_code, phipi_fixed, phiy_fixed, phie_val, theta1);
                else
                    create_mod_file_girf_robust(base_code, phipi_fixed, phiy_fixed, phie_val, '', 0);
                end
                
                % Run Dynare
                evalc('dynare Model_girf_robust noclearall nolog nograph;');
                
                % Compute GIRF metrics
                metrics = compute_girf_metrics_robust(shock_name, shock_size, ...
                    T_burn, H, n_reps, beta_disc, omega_param);
                
                results.CE(ss, ee) = metrics.CE;
                results.LCB(ss, ee) = metrics.LCB_cumul;
                results.e_cumul(ss, ee) = metrics.e_cumul;
                
                fprintf('CE=%+.4f%%, LCB=%.2e, e=%.3f\n', ...
                    metrics.CE*100, metrics.LCB_cumul, metrics.e_cumul);
                
            catch ME
                fprintf('FAILED - %s\n', ME.message);
            end
        end
        
        % Reset theta1 if changed
        if ss == 1
            theta1 = theta1_original;
        end
        
        % Find optimal φ_e
        valid_idx = find(~isnan(results.CE(ss, :)));
        if ~isempty(valid_idx)
            [results.max_CE(ss), idx] = max(results.CE(ss, valid_idx));
            results.optimal_phie_welfare(ss) = phie_grid(valid_idx(idx));
            
            [results.min_LCB(ss), idx] = min(results.LCB(ss, valid_idx));
            results.optimal_phie_LCB(ss) = phie_grid(valid_idx(idx));
        end
    end
    
    % Save results
    save('robustness_no_abatement.mat', 'results');
    fprintf('\nResults saved to robustness_no_abatement.mat\n');
    
end


function create_mod_file_girf_no_abatement(base_code, phipi_val, phiy_val, phie_val, theta1_val)
% Create mod file with no abatement (high theta1)

    new_code = base_code;
    
    % Override Taylor rule parameters AND theta1
    override_str = [...
        'load par_ce;' char(10) ...
        sprintf('phipi = %.8f;', phipi_val) char(10) ...
        sprintf('phiy = %.8f;', phiy_val) char(10) ...
        sprintf('phie = %.8f;', phie_val) char(10) ...
        sprintf('theta1 = %.8f;', theta1_val)];
    
    new_code = regexprep(new_code, 'load par_ce;', override_str);
    
    % Replace stoch_simul
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', ...
        'stoch_simul(order=2, pruning, irf=0, periods=0, nograph);');
    
    % Write file
    fid = fopen('Model_girf_robust.mod', 'w');
    fprintf(fid, '%s', new_code);
    fclose(fid);
    
end


function create_mod_file_girf_robust(base_code, phipi_val, phiy_val, phie_val, param_name, param_val)
% Create mod file for GIRF with parameter override

    new_code = base_code;
    
    % Override Taylor rule parameters
    override_str = [...
        'load par_ce;' char(10) ...
        sprintf('phipi = %.8f;', phipi_val) char(10) ...
        sprintf('phiy = %.8f;', phiy_val) char(10) ...
        sprintf('phie = %.8f;', phie_val)];
    
    % Add parameter override if specified
    if ~isempty(param_name) && param_val ~= 0
        override_str = [override_str char(10) sprintf('%s = %.8f;', param_name, param_val)];
    end
    
    new_code = regexprep(new_code, 'load par_ce;', override_str);
    
    % Replace stoch_simul
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', ...
        'stoch_simul(order=2, pruning, irf=0, periods=0, nograph);');
    
    % Write file
    fid = fopen('Model_girf_robust.mod', 'w');
    fprintf(fid, '%s', new_code);
    fclose(fid);
    
end


function metrics = compute_girf_metrics_robust(shock_name, shock_size, T_burn, H, n_reps, beta_disc, omega_param)
% Compute GIRF metrics with proper CE formula

    global M_ oo_
    
    % Variable indices
    idx_V = strmatch('V', M_.endo_names, 'exact');
    idx_LCB = strmatch('L_CB', M_.endo_names, 'exact');
    idx_e = strmatch('e', M_.endo_names, 'exact');
    shock_idx = strmatch(shock_name, M_.exo_names, 'exact');
    
    dr = oo_.dr;
    n_exo = M_.exo_nbr;
    shock_std = sqrt(diag(M_.Sigma_e));
    
    % Storage
    V_path_with = zeros(H+1, n_reps);
    V_path_no = zeros(H+1, n_reps);
    LCB_path_with = zeros(H+1, n_reps);
    e_girf = zeros(H+1, n_reps);
    
    T_total = T_burn + H + 1;
    
    for rep = 1:n_reps
        rng(rep);
        common_shocks = randn(n_exo, T_total) .* shock_std;
        
        % Baseline (no shock)
        shocks_no = common_shocks;
        y_no = simulate_pruned_2nd_robust(dr, M_, shocks_no, T_total);
        
        % With shock
        shocks_with = common_shocks;
        shocks_with(shock_idx, T_burn+1) = shocks_with(shock_idx, T_burn+1) + shock_size;
        y_with = simulate_pruned_2nd_robust(dr, M_, shocks_with, T_total);
        
        % Store paths
        V_path_with(:, rep) = y_with(idx_V, T_burn+1:T_burn+H+1);
        V_path_no(:, rep) = y_no(idx_V, T_burn+1:T_burn+H+1);
        LCB_path_with(:, rep) = y_with(idx_LCB, T_burn+1:T_burn+H+1);
        e_girf(:, rep) = y_with(idx_e, T_burn+1:T_burn+H+1) - y_no(idx_e, T_burn+1:T_burn+H+1);
    end
    
    disc = beta_disc.^(0:H)';
    
    %% Consumption Equivalent Welfare (V at impact)
    V0_with = mean(V_path_with(1, :));
    V0_no = mean(V_path_no(1, :));
    
    % CE using log approximation (correct for EZ preferences)
    metrics.CE = (1/omega_param) * log(V0_with / V0_no);
    
    %% Cumulative CB Loss (level with shock)
    LCB_mean = mean(LCB_path_with, 2);
    metrics.LCB_cumul = sum(disc .* LCB_mean);
    
    %% Cumulative emissions (GIRF)
    e_mean = mean(e_girf, 2);
    metrics.e_cumul = sum(disc .* e_mean);
    
end


function y_simul = simulate_pruned_2nd_robust(dr, M_, shocks, T)
% Pruned second-order simulation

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


function print_summary_table(all_results, phie_grid)
% Print summary table to console

    fprintf('\n');
    fprintf('================================================================================\n');
    fprintf('  SUMMARY: OPTIMAL φ_e ACROSS SPECIFICATIONS\n');
    fprintf('================================================================================\n\n');
    
    fprintf('%-20s | %-12s %-12s | %-12s %-12s\n', ...
        'Parameter', 'φ_e(Welf)', 'CE(%)', 'φ_e(LCB)', 'LCB');
    fprintf('%s\n', repmat('-', 1, 75));
    
    % Risk aversion
    if isfield(all_results, 'sig')
        r = all_results.sig;
        for pp = 1:length(r.param_values)
            label = sprintf('σ = %.0f', r.param_values(pp));
            if r.param_values(pp) == r.param_baseline
                label = [label ' (baseline)'];
            end
            fprintf('%-20s | %+12.3f %12.4f | %+12.3f %12.2e\n', ...
                label, r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
        fprintf('%s\n', repmat('-', 1, 75));
    end
    
    % IES
    if isfield(all_results, 'ies')
        r = all_results.ies;
        for pp = 1:length(r.param_values)
            label = sprintf('ψ = %.1f', r.param_values(pp));
            if r.param_values(pp) == r.param_baseline
                label = [label ' (baseline)'];
            end
            fprintf('%-20s | %+12.3f %12.4f | %+12.3f %12.2e\n', ...
                label, r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
        fprintf('%s\n', repmat('-', 1, 75));
    end
    
    % Shock size
    if isfield(all_results, 'shock_size')
        r = all_results.shock_size;
        for pp = 1:length(r.param_values)
            label = sprintf('Shock = %.1f%%', r.param_values(pp)*100);
            if r.param_values(pp) == r.param_baseline
                label = [label ' (baseline)'];
            end
            fprintf('%-20s | %+12.3f %12.4f | %+12.3f %12.2e\n', ...
                label, r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
        fprintf('%s\n', repmat('-', 1, 75));
    end
    
    % Habit
    if isfield(all_results, 'rhoc')
        r = all_results.rhoc;
        for pp = 1:length(r.param_values)
            label = sprintf('ρ_c = %.1f', r.param_values(pp));
            if r.param_values(pp) == r.param_baseline
                label = [label ' (baseline)'];
            end
            fprintf('%-20s | %+12.3f %12.4f | %+12.3f %12.2e\n', ...
                label, r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
        fprintf('%s\n', repmat('-', 1, 75));
    end
    
    % No abatement
    if isfield(all_results, 'no_abatement')
        r = all_results.no_abatement;
        scenarios = {'No Abatement', 'With Abatement (baseline)'};
        for pp = 1:2
            fprintf('%-20s | %+12.3f %12.4f | %+12.3f %12.2e\n', ...
                scenarios{pp}, r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
    end
    
    fprintf('\n');
    
end


function generate_latex_table(all_results, phipi_fixed, phiy_fixed, n_reps)
% Generate LaTeX table for robustness results

    fid = fopen('Robustness_Tables.tex', 'w');
    
    fprintf(fid, '%%%% ============================================================================\n');
    fprintf(fid, '%%%% ROBUSTNESS TABLE: OPTIMAL φ_e ACROSS PARAMETER SPECIFICATIONS\n');
    fprintf(fid, '%%%% ============================================================================\n\n');
    
    fprintf(fid, '\\begin{table}[htbp]\n');
    fprintf(fid, '\\centering\n');
    fprintf(fid, '\\caption{Robustness of Optimal $\\phi_e$ to Model Parameters}\n');
    fprintf(fid, '\\label{tab:robustness}\n');
    fprintf(fid, '\\begin{threeparttable}\n');
    fprintf(fid, '\\small\n');
    fprintf(fid, '\\begin{tabular}{lcccc}\n');
    fprintf(fid, '\\toprule\n');
    fprintf(fid, '& \\multicolumn{2}{c}{Max Welfare} & \\multicolumn{2}{c}{Min $L_{CB}$} \\\\\n');
    fprintf(fid, '\\cmidrule(lr){2-3} \\cmidrule(lr){4-5}\n');
    fprintf(fid, 'Parameter & $\\phi_e^*$ & CE (\\%%) & $\\phi_e^*$ & $L_{CB}$ \\\\\n');
    fprintf(fid, '\\midrule\n');
    
    % Risk aversion
    if isfield(all_results, 'sig')
        r = all_results.sig;
        fprintf(fid, '\\multicolumn{5}{l}{\\textit{Risk Aversion ($\\sigma$)}} \\\\\n');
        for pp = 1:length(r.param_values)
            if r.param_values(pp) == r.param_baseline
                label = sprintf('$\\sigma = %.0f$ (baseline)', r.param_values(pp));
            else
                label = sprintf('$\\sigma = %.0f$', r.param_values(pp));
            end
            fprintf(fid, '\\quad %s & %.3f & %.3f & %.3f & %.2e \\\\\n', ...
                label, r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
        fprintf(fid, '\\addlinespace\n');
    end
    
    % IES
    if isfield(all_results, 'ies')
        r = all_results.ies;
        fprintf(fid, '\\multicolumn{5}{l}{\\textit{Intertemporal Elasticity of Substitution ($\\psi$)}} \\\\\n');
        for pp = 1:length(r.param_values)
            if r.param_values(pp) == r.param_baseline
                label = sprintf('$\\psi = %.1f$ (baseline)', r.param_values(pp));
            else
                label = sprintf('$\\psi = %.1f$', r.param_values(pp));
            end
            fprintf(fid, '\\quad %s & %.3f & %.3f & %.3f & %.2e \\\\\n', ...
                label, r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
        fprintf(fid, '\\addlinespace\n');
    end
    
    % Shock size
    if isfield(all_results, 'shock_size')
        r = all_results.shock_size;
        fprintf(fid, '\\multicolumn{5}{l}{\\textit{Carbon Tax Shock Size}} \\\\\n');
        for pp = 1:length(r.param_values)
            if r.param_values(pp) == r.param_baseline
                label = sprintf('%.1f\\%% (baseline)', r.param_values(pp)*100);
            else
                label = sprintf('%.1f\\%%', r.param_values(pp)*100);
            end
            fprintf(fid, '\\quad %s & %.3f & %.3f & %.3f & %.2e \\\\\n', ...
                label, r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
        fprintf(fid, '\\addlinespace\n');
    end
    
    % Habit
    if isfield(all_results, 'rhoc')
        r = all_results.rhoc;
        fprintf(fid, '\\multicolumn{5}{l}{\\textit{Habit Persistence ($\\rho_c$)}} \\\\\n');
        for pp = 1:length(r.param_values)
            if r.param_values(pp) == r.param_baseline
                label = sprintf('$\\rho_c = %.1f$ (baseline)', r.param_values(pp));
            else
                label = sprintf('$\\rho_c = %.1f$', r.param_values(pp));
            end
            fprintf(fid, '\\quad %s & %.3f & %.3f & %.3f & %.2e \\\\\n', ...
                label, r.optimal_phie_welfare(pp), r.max_CE(pp)*100, ...
                r.optimal_phie_LCB(pp), r.min_LCB(pp));
        end
        fprintf(fid, '\\addlinespace\n');
    end
    
    % No abatement
    if isfield(all_results, 'no_abatement')
        r = all_results.no_abatement;
        fprintf(fid, '\\multicolumn{5}{l}{\\textit{Abatement Technology}} \\\\\n');
        fprintf(fid, '\\quad No Abatement & %.3f & %.3f & %.3f & %.2e \\\\\n', ...
            r.optimal_phie_welfare(1), r.max_CE(1)*100, ...
            r.optimal_phie_LCB(1), r.min_LCB(1));
        fprintf(fid, '\\quad With Abatement (baseline) & %.3f & %.3f & %.3f & %.2e \\\\\n', ...
            r.optimal_phie_welfare(2), r.max_CE(2)*100, ...
            r.optimal_phie_LCB(2), r.min_LCB(2));
    end
    
    fprintf(fid, '\\bottomrule\n');
    fprintf(fid, '\\end{tabular}\n');
    fprintf(fid, '\\begin{tablenotes}\n');
    fprintf(fid, '\\footnotesize\n');
    fprintf(fid, '\\item \\textit{Notes:} Optimal $\\phi_e$ computed holding $\\phi_\\pi = %.2f$ and $\\phi_y = %.2f$ fixed at baseline values. ', phipi_fixed, phiy_fixed);
    fprintf(fid, 'Results based on %d GIRF replications with order=2 pruning. ', n_reps);
    fprintf(fid, 'CE denotes consumption-equivalent welfare (negative values indicate welfare loss from carbon tax). ');
    fprintf(fid, '$L_{CB}$ is the cumulative discounted central bank loss.\n');
    fprintf(fid, '\\end{tablenotes}\n');
    fprintf(fid, '\\end{threeparttable}\n');
    fprintf(fid, '\\end{table}\n');
    
    fclose(fid);
    
    fprintf('LaTeX table saved to Robustness_Tables.tex\n');
    
end
