%% ========================================================================
%  OPTIMAL TAYLOR RULE: COMPREHENSIVE COMPARISON
%  ========================================================================
%  Compares multiple optimization criteria:
%  
%  OSR (Order=1):
%    1. OSR with L_CB weights (pi, y_gap, dr)
%  
%  GIRF (Order=2):
%    2. GIRF Max Welfare (CE)
%    3. GIRF Min CB Loss (L_CB)
%    4. GIRF Min Emissions
%  
%  USAGE:
%    Optimal_Taylor_Comprehensive              % Use defaults
%    Optimal_Taylor_Comprehensive(100, 0.01, 'eps_tau', 'results_comprehensive.mat')
%    Optimal_Taylor_Comprehensive(200, 0.02, 'eps_tau_news', 'results_news.mat')
%  
%  INPUTS (all optional):
%    n_reps_in     - Number of GIRF replications (default: 100)
%    shock_size_in - Size of shock (default: 0.01)
%    shock_name_in - 'eps_tau' or 'eps_tau_news' (default: 'eps_tau')
%    output_file   - Name of output .mat file (default: 'results_comprehensive.mat')
%  ========================================================================

function Compute_Optimal_Taylor(n_reps_in, shock_size_in, shock_name_in, output_file)

%% Parse inputs - use defaults if not provided
if nargin < 1 || isempty(n_reps_in)
    n_reps = 100;
else
    n_reps = n_reps_in;
end

if nargin < 2 || isempty(shock_size_in)
    shock_size = 0.01;
else
    shock_size = shock_size_in;
end

if nargin < 3 || isempty(shock_name_in)
    shock_name = 'eps_tau';
else
    shock_name = shock_name_in;
end

if nargin < 4 || isempty(output_file)
    output_file = 'results_comprehensive.mat';
else
    % Ensure .mat extension
    if ~endsWith(output_file, '.mat')
        output_file = [output_file '.mat'];
    end
end

clc; close all;
global M_ oo_ options_
%% Setup
run Parameters.m
run ComputeSS_with_abatement.m

fprintf('========================================================\n');
fprintf('  OPTIMAL TAYLOR RULE: COMPREHENSIVE COMPARISON\n');
fprintf('========================================================\n\n');

fprintf('Settings:\n');
fprintf('  Shock: %s\n', shock_name);
fprintf('  Shock size: %.2f%%\n', shock_size*100);
fprintf('  GIRF replications: %d\n', n_reps);
fprintf('  Output file: %s\n\n', output_file);

fprintf('Loss function:\n');
fprintf('  L_CB (model):  pidev^2 + 1.042*y_gap^2 + 0.077*dr^2\n\n');

%% Read base model
base_code = fileread('Model.mod');

%% ========================================================================
%  SECTION 1: OSR METHODS (Order=1)
%  ========================================================================

fprintf('========================================\n');
fprintf('  OSR METHODS (Order=1)\n');
fprintf('========================================\n\n');

% --- OSR with L_CB weights ---
fprintf('--- OSR with L_CB weights ---\n');

% Standard

    create_mod_file_osr_LCB(base_code, false);
    dynare Model_osr noclearall nolog nograph;
    osr_LCB_std.phipi = M_.params(strmatch('phipi', M_.param_names, 'exact'));
    osr_LCB_std.phiy = M_.params(strmatch('phiy', M_.param_names, 'exact'));
    osr_LCB_std.phie = 0;
    osr_LCB_std.loss = oo_.osr.objective_function;
    osr_LCB_std.success = true;
    fprintf('  Standard:  phipi=%.3f, phiy=%.3f, Loss=%.6f\n', ...
        osr_LCB_std.phipi, osr_LCB_std.phiy, osr_LCB_std.loss);


% Augmented
 

try
    create_mod_file_osr_LCB(base_code, true);
    dynare Model_osr noclearall nolog nograph;
    osr_LCB_aug.phipi = M_.params(strmatch('phipi', M_.param_names, 'exact'));
    osr_LCB_aug.phiy = M_.params(strmatch('phiy', M_.param_names, 'exact'));
    osr_LCB_aug.phie = M_.params(strmatch('phie', M_.param_names, 'exact'));
    osr_LCB_aug.loss = oo_.osr.objective_function;
    osr_LCB_aug.success = true;
    fprintf('  Augmented: phipi=%.3f, phiy=%.3f, phie=%.3f, Loss=%.6f\n\n', ...
        osr_LCB_aug.phipi, osr_LCB_aug.phiy, osr_LCB_aug.phie, osr_LCB_aug.loss);
catch ME
    fprintf('  Augmented: FAILED - %s\n\n', ME.message);
    osr_LCB_aug.success = false;
end

%% ========================================================================
%  SECTION 2: GIRF METHODS (Order=2)
%  ========================================================================

fprintf('========================================\n');
fprintf('  GIRF METHODS (Order=2)\n');
fprintf('========================================\n\n');

% Define grid
if osr_LCB_aug.success
    phipi_center = osr_LCB_aug.phipi;
    phiy_center = osr_LCB_aug.phiy;
    phie_center = osr_LCB_aug.phie;
else
    phipi_center = 2.0;
    phiy_center = 0.08;
    phie_center = 0.03;
end

% 1. INFLATION (9 points)
% Logic: Very dense near the Taylor Principle floor (1.1-1.5) where optimal rules 
% often cluster, spreading out for hawkish values.
% Includes exactly 1.5 (Standard).
phipi_grid = [1.1, 1.2, 1.3, 1.4, 1.5, 1.75, 2.0, 2.5, 3.0]; 

% 2. OUTPUT GAP (10 points)
% Logic: Covers strict inflation targeting (0) through standard (0.125) 
% up to dual mandate (0.5).
phiy_grid  = [0.0, 0.05, 0.10, 0.125, 0.15, 0.20, 0.25, 0.30, 0.40, 0.50];

% 3. EMISSIONS (11 points)
% Logic: High resolution between 0 and 0.2, where your "Green Cushion" lives.
% Also checks negative values for the "Min Emissions" counterfactual.
phie_grid  = [-0.10, -0.05, 0.00, 0.025, 0.05, 0.075, 0.10, 0.125, 0.15];

% Total Simulations: 9 * 10 * 11 = 810.

fprintf('Grid: phipi=[%.2f : 0.5 : %.2f] (%d points)\n', min(phipi_grid), max(phipi_grid), length(phipi_grid));
fprintf('      phiy =[%.2f : 0.05 : %.2f] (%d points)\n', min(phiy_grid), max(phiy_grid), length(phiy_grid));
fprintf('      phie =[%.3f : 0.05 : %.3f] (%d points)\n\n', min(phie_grid), max(phie_grid), length(phie_grid));

% GIRF settings
T_burn = 500;
H = 40;
beta_disc = betta;
ies_param = ies;

n_total = length(phipi_grid) * length(phiy_grid) * length(phie_grid);
fprintf('Total grid points: %d\n', n_total);
fprintf('Shock: %s, Size: %.2f%%\n\n', shock_name, shock_size*100);

% Storage for all metrics
results = struct();
results.phipi = nan(n_total, 1);
results.phiy = nan(n_total, 1);
results.phie = nan(n_total, 1);
results.CE = nan(n_total, 1);
results.LCB_cumul = nan(n_total, 1);
results.e_cumul = nan(n_total, 1);
results.success = false(n_total, 1);

fprintf('Running GIRF grid search...\n');
tic;

count = 0;
for phipi_val = phipi_grid
    for phiy_val = phiy_grid
        for phie_val = phie_grid
            count = count + 1;
            results.phipi(count) = phipi_val;
            results.phiy(count) = phiy_val;
            results.phie(count) = phie_val;
            
            fprintf('[%4d/%4d] phipi=%.2f, phiy=%.3f, phie=%.3f: ', ...
                count, n_total, phipi_val, phiy_val, phie_val);
            
            try
                create_mod_file_girf(base_code, phipi_val, phiy_val, phie_val);
                evalc('dynare Model_girf noclearall nolog nograph;');
                
                % Compute all GIRF metrics
                metrics = compute_all_girf_metrics(shock_name, shock_size, ...
                    T_burn, H, n_reps, beta_disc, ies_param);
                
                results.CE(count) = metrics.CE;
                results.LCB_cumul(count) = metrics.LCB_cumul;
                results.e_cumul(count) = metrics.e_cumul;
                results.success(count) = true;
                
                fprintf('CE=%.4f%%, LCB=%.2e, e=%.4f\n', ...
                    metrics.CE, metrics.LCB_cumul, metrics.e_cumul);
            catch ME
                fprintf('FAILED - %s\n', ME.message);
            end
        end
    end
end

elapsed = toc;
fprintf('\nGrid search completed in %.1f minutes.\n\n', elapsed/60);

%% Find optima for each criterion
valid_idx = find(results.success);

if ~isempty(valid_idx)
    % 1. Max Welfare (CE)
    [~, idx] = max(results.CE(valid_idx));
    best_CE = valid_idx(idx);
    girf_welfare.phipi = results.phipi(best_CE);
    girf_welfare.phiy = results.phiy(best_CE);
    girf_welfare.phie = results.phie(best_CE);
    girf_welfare.CE = results.CE(best_CE);
    girf_welfare.LCB = results.LCB_cumul(best_CE);
    girf_welfare.e = results.e_cumul(best_CE);
    girf_welfare.success = true;
    
    % 2. Min CB Loss (L_CB)
    [~, idx] = min(results.LCB_cumul(valid_idx));
    best_LCB = valid_idx(idx);
    girf_LCB.phipi = results.phipi(best_LCB);
    girf_LCB.phiy = results.phiy(best_LCB);
    girf_LCB.phie = results.phie(best_LCB);
    girf_LCB.CE = results.CE(best_LCB);
    girf_LCB.LCB = results.LCB_cumul(best_LCB);
    girf_LCB.e = results.e_cumul(best_LCB);
    girf_LCB.success = true;
    
    % 3. Min Emissions
    [~, idx] = min(results.e_cumul(valid_idx));
    best_e = valid_idx(idx);
    girf_emissions.phipi = results.phipi(best_e);
    girf_emissions.phiy = results.phiy(best_e);
    girf_emissions.phie = results.phie(best_e);
    girf_emissions.CE = results.CE(best_e);
    girf_emissions.LCB = results.LCB_cumul(best_e);
    girf_emissions.e = results.e_cumul(best_e);
    girf_emissions.success = true;
    
 
    % 4. STANDARD Taylor Rule(s): restrict to phi_e = 0 (or closest-to-zero fallback)
    %    - Standard (Max Welfare among phi_e=0)
    %    - Standard (Min CB Loss among phi_e=0)

    tol = 1e-10;  % IMPORTANT: allow floating comparisons
    std_mask = abs(results.phie(valid_idx)) < tol;

    if any(std_mask)
        std_pool = valid_idx(std_mask);   % indices in the full results vectors
    else
        % Fallback: take "closest to zero" phi_e among valid points
        [~, rel0] = min(abs(results.phie(valid_idx)));
        closest_phie = results.phie(valid_idx(rel0));

        % take all points at that closest value (in case there are multiple)
        std_pool = valid_idx(abs(results.phie(valid_idx) - closest_phie) < tol);

        warning('No phi_e==0 found in grid (within tol). Using closest phi_e=%.6g (pool size=%d).', ...
            closest_phie, numel(std_pool));
    end

    % ---- (a) Standard rule that MAXIMIZES welfare (CE) within std_pool
    [~, relW] = max(results.CE(std_pool));
    best_std_W = std_pool(relW);

    girf_standard_W.phipi   = results.phipi(best_std_W);
    girf_standard_W.phiy    = results.phiy(best_std_W);
    girf_standard_W.phie    = results.phie(best_std_W);
    girf_standard_W.CE      = results.CE(best_std_W);
    girf_standard_W.LCB     = results.LCB_cumul(best_std_W);
    girf_standard_W.e       = results.e_cumul(best_std_W);
    girf_standard_W.success = true;
    girf_standard_W.note    = 'Standard (phi_e=0): Max CE';

    % ---- (b) Standard rule that MINIMIZES CB loss (LCB) within std_pool
    [~, relC] = min(results.LCB_cumul(std_pool));
    best_std_C = std_pool(relC);

    girf_standard_CB.phipi   = results.phipi(best_std_C);
    girf_standard_CB.phiy    = results.phiy(best_std_C);
    girf_standard_CB.phie    = results.phie(best_std_C);
    girf_standard_CB.CE      = results.CE(best_std_C);
    girf_standard_CB.LCB     = results.LCB_cumul(best_std_C);
    girf_standard_CB.e       = results.e_cumul(best_std_C);
    girf_standard_CB.success = true;
    girf_standard_CB.note    = 'Standard (phi_e=0): Min L_CB';

    % Keep backward compatibility if other scripts expect girf_standard:
    girf_standard = girf_standard_W;
end
    % Optional console check:
    fprintf('\nSTANDARD (phi_e≈0) selections:\n');
    fprintf('  Max CE:   phipi=%.3f phiy=%.3f phie=%.6f CE=%.4g LCB=%.4g e=%.4g\n', ...
        girf_standard_W.phipi, girf_standard_W.phiy, girf_standard_W.phie, ...
        girf_standard_W.CE, girf_standard_W.LCB, girf_standard_W.e);
    fprintf('  Min L_CB: phipi=%.3f phiy=%.3f phie=%.6f CE=%.4g LCB=%.4g e=%.4g\n\n', ...
        girf_standard_CB.phipi, girf_standard_CB.phiy, girf_standard_CB.phie, ...
        girf_standard_CB.CE, girf_standard_CB.LCB, girf_standard_CB.e);
 


%% Save results
settings_struct.n_reps = n_reps;
settings_struct.shock_size = shock_size;
settings_struct.shock_name = shock_name;
settings_struct.T_burn = T_burn;
settings_struct.H = H;

save(output_file, ...
    'osr_LCB_std', 'osr_LCB_aug', ...
    'girf_welfare', 'girf_LCB', 'girf_emissions', ...
    'girf_standard', 'girf_standard_W', 'girf_standard_CB', ...
    'results', 'phipi_grid', 'phiy_grid', 'phie_grid', 'settings_struct');

end  
% End of main function

%% ========================================================================
%  HELPER FUNCTIONS 
%  ========================================================================

function create_mod_file_osr_LCB(base_code, include_emissions)
    new_code = base_code;
    
    override_str = [...
        'load par_ce;' char(10) ...
        'phipi = 2.0;' char(10) ...
        'phiy = 0.08;' char(10) ...
        'phie = 0.0;'];
    new_code = regexprep(new_code, 'load par_ce;', override_str);
    
    % FIXED: Remove stoch_simul line - use [^;]*; to handle complex options
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', '');
    
    if include_emissions
        osr_block = [...
            char(10) char(10) ...
            'osr_params phipi, phiy, phie;' char(10) char(10) ...
            'osr_params_bounds;' char(10) ...
            '    phipi, 1.1, 3.0;' char(10) ...
            '    phiy, 0.0, 0.5;' char(10) ...
            '    phie, -0.2, 0.3;' char(10) ...
            'end;' char(10) char(10) ...
            'optim_weights;' char(10) ...
            '    pidev 1.0;' char(10) ...
            '    y_gap 1.042;' char(10) ...
            '    dr 0.077;' char(10) ...
            'end;' char(10) char(10) ...
            'stoch_simul(order=1, irf=0, periods=0, nograph);' char(10) ...
            'osr(opt_algo=9, nograph) pidev y_gap dr;' char(10)];
    else
        osr_block = [...
            char(10) char(10) ...
            'osr_params phipi, phiy;' char(10) char(10) ...
            'osr_params_bounds;' char(10) ...
            '    phipi, 1.1, 3.0;' char(10) ...
            '    phiy, 0.0, 0.5;' char(10) ...
            'end;' char(10) char(10) ...
            'optim_weights;' char(10) ...
            '    pidev 1.0;' char(10) ...
            '    y_gap 1.042;' char(10) ...
            '    dr 0.077;' char(10) ...
            'end;' char(10) char(10) ...
             'stoch_simul(order=1, irf=0, periods=0, nograph);' char(10) ...
            'osr(opt_algo=9, nograph) pidev y_gap dr;' char(10)];
    end
    
    new_code = [new_code, osr_block];
    
    fid = fopen('Model_osr.mod', 'w');
    fprintf(fid, '%s', new_code);
    fclose(fid);
end


function create_mod_file_girf(base_code, phipi_val, phiy_val, phie_val)
    new_code = base_code;
    
    override_str = [...
        'load par_ce;' char(10) ...
        sprintf('phipi = %.8f;', phipi_val) char(10) ...
        sprintf('phiy = %.8f;', phiy_val) char(10) ...
        sprintf('phie = %.8f;', phie_val)];
    new_code = regexprep(new_code, 'load par_ce;', override_str);
    
    % FIXED: Replace stoch_simul line - use [^;]*; to handle complex options
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', ...
        'stoch_simul(order=2, pruning, irf=0, periods=0, nograph);');
    
    fid = fopen('Model_girf.mod', 'w');
    fprintf(fid, '%s', new_code);
    fclose(fid);
end


function metrics = compute_all_girf_metrics(shock_name, shock_size, T_burn, H, n_reps, beta_disc, ies_param)
    global M_ oo_

    % Variable indices
    idx_V   = strmatch('V',    M_.endo_names, 'exact');
    idx_LCB = strmatch('L_CB', M_.endo_names, 'exact');
    idx_e   = strmatch('e',    M_.endo_names, 'exact');
    shock_idx = strmatch(shock_name, M_.exo_names, 'exact');

    % Parameter needed for CE conversion
    idx_omega = strmatch('omega', M_.param_names, 'exact');
    if isempty(idx_omega)
        error('Parameter omega not found in M_.param_names. Needed for CE conversion.');
    end
    omega = M_.params(idx_omega);

    dr = oo_.dr;
    n_exo = M_.exo_nbr;
    shock_std = sqrt(diag(M_.Sigma_e));

    % Storage
    V_path_with  = zeros(H+1, n_reps);
    V_path_no    = zeros(H+1, n_reps);

    % IMPORTANT: store differences for objects you will aggregate
    dLCB_path    = zeros(H+1, n_reps);
    de_path      = zeros(H+1, n_reps);

    T_total = T_burn + H + 1;

    for rep = 1:n_reps
        rng(rep);

        common_shocks = randn(n_exo, T_total) .* shock_std;

        % Baseline
        shocks_no = common_shocks;
        y_no = simulate_pruned_2nd(dr, M_, shocks_no, T_total);

        % With impulse
        shocks_with = common_shocks;
        shocks_with(shock_idx, T_burn+1) = shocks_with(shock_idx, T_burn+1) + shock_size;
        y_with = simulate_pruned_2nd(dr, M_, shocks_with, T_total);

        % Paths over the IRF window (including impact)
        V_path_with(:, rep) = y_with(idx_V,   T_burn+1:T_burn+H+1);
        V_path_no(:, rep)   = y_no(idx_V,     T_burn+1:T_burn+H+1);

        % Differences (WITH - NO)
        dLCB_path(:, rep)   = y_with(idx_LCB, T_burn+1:T_burn+H+1) - y_no(idx_LCB, T_burn+1:T_burn+H+1);
        de_path(:, rep)     = y_with(idx_e,   T_burn+1:T_burn+H+1) - y_no(idx_e,   T_burn+1:T_burn+H+1);
    end

    disc = beta_disc.^(0:H)';

    % ==========================================================
    % (A) Consumption-equivalent welfare change (impact date)
    % ==========================================================
    % Impact values averaged across replications
    V0_with = mean(V_path_with(1, :));   % t0 = T_burn+1
    V0_no   = mean(V_path_no(1, :));

    % CE implied by homogeneity: V scales like (c_eff)^omega holding leisure fixed
    % CE in levels (fraction). Multiply by 100 if you want percent.

metrics.CE =   100 * ((V0_with / V0_no)^(1/.4)  -1);

% Option 2: Store as percentage directly
    % ==========================================================
    % (B) Cumulative incremental CB loss
    % ==========================================================
    dLCB_mean = mean(dLCB_path, 2);
    metrics.LCB_cumul = sum(disc .* dLCB_mean);

    % ==========================================================
    % (C) Cumulative emissions deviation (incremental)
    % ==========================================================
    de_mean = mean(de_path, 2);
    metrics.e_cumul = sum(disc .* de_mean);
end


function y_simul = simulate_pruned_2nd(dr, M_, shocks, T)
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
        
        y1 = ghx * (x1 + x2) + ghu * u;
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
