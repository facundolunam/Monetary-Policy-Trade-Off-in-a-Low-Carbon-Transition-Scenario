function Compute_Optimal_Taylor_Parallel(n_reps_in, shock_size_in, shock_name_in, output_file)
    %% 1. INPUT PARSING
    if nargin < 1 || isempty(n_reps_in), n_reps = 100; else, n_reps = n_reps_in; end
    if nargin < 2 || isempty(shock_size_in), shock_size = 0.01; else, shock_size = shock_size_in; end
    if nargin < 3 || isempty(shock_name_in), shock_name = 'eps_tau'; else, shock_name = shock_name_in; end
    if nargin < 4 || isempty(output_file), output_file = 'results_comprehensive_par.mat'; end
    if ~endsWith(output_file, '.mat'), output_file = [output_file '.mat']; end

    % Clean environment
    clc; close all;
    
    % Global access required for initial setup
    global M_ oo_ options_ 

    %% 2. SETUP & BASE RUN
    run Parameters.m
    run ComputeSS_with_abatement.m
    
    fprintf('========================================================\n');
    fprintf('  OPTIMAL TAYLOR RULE: PARALLELIZED (Robust V2)\n');
    fprintf('========================================================\n');
    
    % Create the MOD file
    create_mod_file_osr_LCB(fileread('Model.mod'), true); 
    
    fprintf('Initializing Dynare structures (One-time run)...\n');
    evalc('dynare Model_osr noclearall nolog nograph;');
    
    % --- SAFETY PATCH: Ensure options_.steadystate exists ---
    if ~isfield(options_, 'steadystate')
        options_.steadystate = struct();
    end
    if ~isfield(options_.steadystate, 'nocheck')
        options_.steadystate.nocheck = 0; 
    end

    % Save Template structures to local variables
    M_base = M_;
    oo_base = oo_;
    options_base = options_;
    
    % Parameter Indices
    idx_phipi = strmatch('phipi', M_base.param_names, 'exact');
    idx_phiy  = strmatch('phiy',  M_base.param_names, 'exact');
    idx_phie  = strmatch('phie',  M_base.param_names, 'exact');
    
    % Constants
    beta_disc = betta; 
    ies_param = ies;

    %% 3. DEFINE GRID
    phipi_vals = [1.1, 1.2, 1.3, 1.4, 1.5, 1.75, 2.0, 2.5, 3.0]; 
    phiy_vals  = [0.0, 0.05, 0.10, 0.125, 0.15, 0.20, 0.25, 0.30, 0.40, 0.50];
    phie_vals  = [-0.10, -0.05, 0.00, 0.025, 0.05, 0.075, 0.10, 0.125, 0.15];

    [G_pi, G_y, G_e] = ndgrid(phipi_vals, phiy_vals, phie_vals);
    flat_pi = G_pi(:);
    flat_y  = G_y(:);
    flat_e  = G_e(:);
    n_total = numel(flat_pi);

    fprintf('Total Simulations: %d\n', n_total);
    fprintf('Starting Parallel Loop...\n');

    % Pre-allocate
    res_phipi = nan(n_total, 1);
    res_phiy  = nan(n_total, 1);
    res_phie  = nan(n_total, 1);
    res_CE    = nan(n_total, 1);
    res_LCB   = nan(n_total, 1);
    res_e     = nan(n_total, 1);
    res_success = false(n_total, 1);

    %% 4. PARALLEL LOOP
    tic;
    
    % Capture current directory to pass to workers
    current_path = pwd;

    parfor i = 1:n_total
        % --- SAFETY PATCH: Ensure Worker sees the files ---
        % 'exist' is allowed in parfor; 'which' is not.
        if exist('Model_osr_static', 'file') ~= 2
             addpath(current_path);
        end
        % --------------------------------------------------

        % 1. Localize
        M_local = M_base;
        oo_local = oo_base;
        options_local = options_base;
        
        % 2. Update Parameters
        current_pi = flat_pi(i);
        current_y  = flat_y(i);
        current_e  = flat_e(i);
        
        M_local.params(idx_phipi) = current_pi;
        M_local.params(idx_phiy)  = current_y;
        M_local.params(idx_phie)  = current_e;
        
        % 3. Solve (Robust Call)
        try
            % resol(0,...) forces Steady State calculation
            [dr, info] = resol(0, M_local, options_local, oo_local);
            
            if info(1) == 0
                % 4. Simulate
                metrics = compute_girf_metrics_par(dr, M_local, shock_name, shock_size, ...
                    100, 40, n_reps, beta_disc, ies_param);
                
                res_phipi(i) = current_pi;
                res_phiy(i)  = current_y;
                res_phie(i)  = current_e;
                res_CE(i)    = metrics.CE;
                res_LCB(i)   = metrics.LCB_cumul;
                res_e(i)     = metrics.e_cumul;
                res_success(i) = true;
            end
        catch 
            % Silent fail for this specific point
        end
    end
    
    elapsed = toc;
    fprintf('Parallel Grid search completed in %.1f minutes.\n', elapsed/60);

    %% 5. RECONSTRUCT RESULTS & SAVE
    results.phipi = res_phipi;
    results.phiy  = res_phiy;
    results.phie  = res_phie;
    results.CE    = res_CE;
    results.LCB_cumul = res_LCB;
    results.e_cumul   = res_e;
    results.success   = res_success;

    % --- Find Optima ---
    valid_idx = find(results.success);
    if isempty(valid_idx)
        error('All simulations failed! Check model specification.');
    end
    
    % Augmented Max Welfare
    [~, idx] = max(results.CE(valid_idx)); best_CE = valid_idx(idx);
    girf_welfare = extract_res(results, best_CE);
    
    % Augmented Min Loss
    [~, idx] = min(results.LCB_cumul(valid_idx)); best_LCB = valid_idx(idx);
    girf_LCB = extract_res(results, best_LCB);
    
    % Standard Rules (phi_e ~ 0)
    tol = 1e-10;
    std_pool = valid_idx(abs(results.phie(valid_idx)) < tol);
    if isempty(std_pool)
        [~, rel0] = min(abs(results.phie(valid_idx)));
        std_pool = valid_idx(abs(results.phie(valid_idx) - results.phie(valid_idx(rel0))) < tol);
    end
    
    [~, relW] = max(results.CE(std_pool)); best_std_W = std_pool(relW);
    girf_standard_W = extract_res(results, best_std_W);
    
    [~, relC] = min(results.LCB_cumul(std_pool)); best_std_C = std_pool(relC);
    girf_standard_CB = extract_res(results, best_std_C);

    girf_standard = girf_standard_W;

    % Dummy OSR for file compatibility
    osr_LCB_std.loss = 0; osr_LCB_aug.loss = 0; 
    
    settings_struct.n_reps = n_reps;
    settings_struct.shock_size = shock_size;
    settings_struct.shock_name = shock_name;
    
    save(output_file, 'girf_welfare', 'girf_LCB', ...
        'girf_standard', 'girf_standard_W', 'girf_standard_CB', ...
        'results', 'phipi_vals', 'phiy_vals', 'phie_vals', 'settings_struct');
        
    fprintf('Results saved to %s\n', output_file);
end

%% ========================================================================
%  HELPER FUNCTIONS 
%  ========================================================================

function s = extract_res(res, idx)
    s.phipi = res.phipi(idx);
    s.phiy  = res.phiy(idx);
    s.phie  = res.phie(idx);
    s.CE    = res.CE(idx);
    s.LCB   = res.LCB_cumul(idx);
    s.e     = res.e_cumul(idx);
    s.success = true;
end

function metrics = compute_girf_metrics_par(dr, M_, shock_name, shock_size, T_burn, H, n_reps, beta_disc, ies_param)
    idx_V   = strmatch('V',    M_.endo_names, 'exact');
    idx_LCB = strmatch('L_CB', M_.endo_names, 'exact');
    idx_e   = strmatch('e',    M_.endo_names, 'exact');
    shock_idx = strmatch(shock_name, M_.exo_names, 'exact');
    
    idx_omega = strmatch('omega', M_.param_names, 'exact');
    omega = M_.params(idx_omega);
    
    n_exo = M_.exo_nbr;
    shock_std = sqrt(diag(M_.Sigma_e));
    
    V_path_with  = zeros(H+1, n_reps);
    V_path_no    = zeros(H+1, n_reps);
    dLCB_path    = zeros(H+1, n_reps);
    de_path      = zeros(H+1, n_reps);
    
    T_total = T_burn + H + 1;
    
    for rep = 1:n_reps
        common_shocks = randn(n_exo, T_total) .* shock_std;
        
        shocks_no = common_shocks;
        y_no = simulate_pruned_2nd(dr, M_, shocks_no, T_total);
        
        shocks_with = common_shocks;
        shocks_with(shock_idx, T_burn+1) = shocks_with(shock_idx, T_burn+1) + shock_size;
        y_with = simulate_pruned_2nd(dr, M_, shocks_with, T_total);
        
        V_path_with(:, rep) = y_with(idx_V,   T_burn+1:T_burn+H+1);
        V_path_no(:, rep)   = y_no(idx_V,     T_burn+1:T_burn+H+1);
        dLCB_path(:, rep)   = y_with(idx_LCB, T_burn+1:T_burn+H+1) - y_no(idx_LCB, T_burn+1:T_burn+H+1);
        de_path(:, rep)     = y_with(idx_e,   T_burn+1:T_burn+H+1) - y_no(idx_e,   T_burn+1:T_burn+H+1);
    end
    
    disc = beta_disc.^(0:H)';
    V0_with = mean(V_path_with(1, :));
    V0_no   = mean(V_path_no(1, :));
    
    metrics.CE = 100 * ((V0_with / V0_no)^(1/omega) - 1);
    metrics.LCB_cumul = sum(disc .* mean(dLCB_path, 2));
    metrics.e_cumul   = sum(disc .* mean(de_path, 2));
end

function create_mod_file_osr_LCB(base_code, include_emissions)
    new_code = base_code;
    override_str = ['load par_ce;' char(10) 'phipi = 2.0;' char(10) 'phiy = 0.08;' char(10) 'phie = 0.0;'];
    new_code = regexprep(new_code, 'load par_ce;', override_str);
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', '');
    
    if include_emissions
        osr_block = [char(10) 'osr_params phipi, phiy, phie;' char(10) 'osr_params_bounds; phipi, 1.1, 3.0; phiy, 0.0, 0.5; phie, -0.2, 0.3; end;' char(10) 'optim_weights; pidev 1.0; y_gap 1.042; dr 0.077; end;' char(10) 'stoch_simul(order=1, irf=0, periods=0, nograph);' char(10) 'osr(opt_algo=9, nograph) pidev y_gap dr;' char(10)];
    else
        osr_block = [char(10) 'osr_params phipi, phiy;' char(10) 'osr_params_bounds; phipi, 1.1, 3.0; phiy, 0.0, 0.5; end;' char(10) 'optim_weights; pidev 1.0; y_gap 1.042; dr 0.077; end;' char(10) 'stoch_simul(order=1, irf=0, periods=0, nograph);' char(10) 'osr(opt_algo=9, nograph) pidev y_gap dr;' char(10)];
    end
    
    fid = fopen('Model_osr.mod', 'w'); fprintf(fid, '%s', [new_code, osr_block]); fclose(fid);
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