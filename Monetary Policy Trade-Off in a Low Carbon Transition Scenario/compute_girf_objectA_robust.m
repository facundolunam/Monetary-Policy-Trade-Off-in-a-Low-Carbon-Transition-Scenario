function girf = compute_girf_objectA(shock_name, shock_size, burnin, IRF_periods, nreps, vars_to_save, var_type)
% =========================================================================
%  OBJECT A GIRF:
%   - Long burn-in to draw initial state from ergodic distribution
%   - Random shocks ONLY during burn-in (t=1..burnin)
%   - IRF window shocks shut down (t=burnin+1..burnin+IRF_periods are zero)
%
%  FIXED: Robust transformations that handle edge cases
% =========================================================================
    global M_ oo_ options_
    
    % --- Variable indices
    n_vars = numel(vars_to_save);
    var_pos = nan(n_vars, 1);
    for j = 1:n_vars
        idx = strmatch(vars_to_save{j}, M_.endo_names, 'exact');
        if isempty(idx)
            error('Endogenous variable not found: %s', vars_to_save{j});
        end
        var_pos(j) = idx;
    end
    
    shock_pos = strmatch(shock_name, M_.exo_names, 'exact');
    if isempty(shock_pos)
        error('Exogenous shock not found: %s', shock_name);
    end
    
    % --- Covariance for random shocks
    exo_var = diag(M_.Sigma_e);
    i_exo_var = find(exo_var > 0); 
    nxs = numel(i_exo_var);
    chol_S = chol(M_.Sigma_e(i_exo_var, i_exo_var), 'lower');
    
    % --- Storage
    IRF_mat = NaN(n_vars, IRF_periods, nreps);
    starting_point = oo_.dr.ys;
    
    % Simulation Settings
    maxlag    = M_.maximum_lag;
    start_col = maxlag + burnin + 1;
    end_col   = start_col + IRF_periods - 1;
    T = burnin + IRF_periods;
    
    % Store steady state for reference
    ys = oo_.dr.ys;
    
    for rep = 1:nreps
        rng(rep);
        
        % 1. Baseline Shocks (Random in burnin, 0 in IRF window)
        shocks_base = zeros(T, M_.exo_nbr);
        Z = randn(burnin, nxs);
        shocks_base(1:burnin, i_exo_var) = Z * chol_S'; 
        
        % 2. Impulse Shocks (Copy baseline, add deterministic shock at t0)
        shocks_imp = shocks_base;
        shocks_imp(burnin+1, shock_pos) = shocks_imp(burnin+1, shock_pos) + shock_size;
        
        % 3. Simulate
        y_base  = simult_(M_, options_, starting_point, oo_.dr, shocks_base, options_.order);
        y_shock = simult_(M_, options_, starting_point, oo_.dr, shocks_imp,  options_.order);
        
        % 4. Extract IRF Window
        base_win  = y_base(:,  start_col:end_col);
        shock_win = y_shock(:, start_col:end_col);
        
        % 5. Transform with ROBUST methods
        for j = 1:n_vars
            vname = vars_to_save{j};
            tp = var_type(vname);
            b = base_win(var_pos(j), :)';   % Baseline path
            s = shock_win(var_pos(j), :)';  % Shocked path
            ss_val = ys(var_pos(j));        % Steady state value
            
            IRF_mat(j, :, rep) = robust_transform(b, s, ss_val, tp, vname);
        end
    end
    
    % --- Statistics (force real to remove numerical noise)
    IRF_mat = real(IRF_mat);
    
    girf.t    = (0:IRF_periods-1)';
    girf.mean = squeeze(mean(IRF_mat, 3))';
    girf.p16  = squeeze(prctile(IRF_mat, 16, 3))';
    girf.p84  = squeeze(prctile(IRF_mat, 84, 3))';
    girf.std  = squeeze(std(IRF_mat, 0, 3))';
    
    % Store steady state values
    ss = struct();
    for j = 1:n_vars
        ss.(vars_to_save{j}) = ys(var_pos(j));
    end
    girf.ss = ss;
    
    % Metadata
    girf.meta.var_pos   = var_pos;
    girf.meta.shock_pos = shock_pos;
    girf.meta.nreps     = nreps;
    girf.meta.burnin    = burnin;
end


function irf_val = robust_transform(b, s, ss_val, transform_type, vname)
% =========================================================================
% ROBUST_TRANSFORM: Compute IRF transformation handling edge cases
%
% Inputs:
%   b  - baseline path (T x 1)
%   s  - shocked path (T x 1)
%   ss_val - steady state value (scalar)
%   transform_type - 'level_log', 'level_ratio', 'gross_log', etc.
%   vname - variable name (for warnings)
%
% Output:
%   irf_val - transformed IRF (T x 1)
% =========================================================================

    T = length(b);
    irf_val = zeros(T, 1);
    
    % Small tolerance for numerical issues
    tol = 1e-10;
    
    switch transform_type
        
        case 'level_log'
            % 100 * (log(s) - log(b)) ≈ 100 * (s - b) / b for small changes
            % Use log for positive values, linear approximation otherwise
            
            for t = 1:T
                if b(t) > tol && s(t) > tol
                    % Both positive: use log difference
                    irf_val(t) = 100 * (log(s(t)) - log(b(t)));
                elseif abs(b(t)) > tol
                    % Baseline nonzero: use percent deviation
                    irf_val(t) = 100 * (s(t) - b(t)) / abs(b(t));
                elseif abs(ss_val) > tol
                    % Use steady state as reference
                    irf_val(t) = 100 * (s(t) - b(t)) / abs(ss_val);
                else
                    % Fallback: report level difference scaled by 100
                    irf_val(t) = 100 * (s(t) - b(t));
                end
            end
            
        case 'level_ratio'
            % 100 * (s/b - 1) = percent deviation
            
            for t = 1:T
                if abs(b(t)) > tol
                    irf_val(t) = 100 * (s(t) / b(t) - 1);
                elseif abs(ss_val) > tol
                    irf_val(t) = 100 * (s(t) - b(t)) / abs(ss_val);
                else
                    irf_val(t) = 100 * (s(t) - b(t));
                end
            end
            
        case 'gross_log'
            % 400 * log(s/b) for gross rates (pi, r, spreads)
            % These should always be positive in levels
            
            for t = 1:T
                if b(t) > tol && s(t) > tol
                    irf_val(t) = 400 * log(s(t) / b(t));
                elseif abs(b(t)) > tol
                    % Linear approximation: 400 * (s - b) / b
                    irf_val(t) = 400 * (s(t) - b(t)) / b(t);
                else
                    % Fallback: level difference in annualized terms
                    irf_val(t) = 400 * (s(t) - b(t));
                end
            end
            
        case 'gross_rate'
            % 400 * ((s - 1) - (b - 1)) = 400 * (s - b)
            % For gross rates expressed as 1 + r
            irf_val = 400 * (s - b);
            
        case 'level_diff'
            % Simple level difference
            irf_val = s - b;
            
        case 'level_pct_ss'
            % Percent deviation from steady state
            if abs(ss_val) > tol
                irf_val = 100 * (s - b) / abs(ss_val);
            else
                irf_val = 100 * (s - b);
            end
            
        otherwise
            % Default: level difference
            irf_val = s - b;
            warning('Unknown transform type "%s" for variable "%s". Using level difference.', ...
                transform_type, vname);
    end
    
    % Final cleanup: ensure real values
    irf_val = real(irf_val);
    
    % Check for any remaining NaN/Inf
    bad_idx = ~isfinite(irf_val);
    if any(bad_idx)
        warning('Variable "%s" has %d non-finite IRF values. Setting to 0.', ...
            vname, sum(bad_idx));
        irf_val(bad_idx) = 0;
    end
end
