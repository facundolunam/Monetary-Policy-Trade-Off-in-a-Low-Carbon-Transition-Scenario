%% ========================================================================
%  GIRF WORKFLOW WRAPPER (Order=2, pruning) + SAVE .mat
%  ========================================================================
%  Workflow:
%   1) Set Taylor rule parameters (phipi, phiy, phie)
%   2) Choose shock (name, size)
%   3) Run Dynare on your base Model.mod with those parameters
%   4) Compute GIRFs using the "common shocks + deterministic bump" approach
%   5) Transform units correctly by variable type (levels vs gross rates)
%   6) Save IRFs (mean + 16-84 bands) into a .mat file you can load later
%
%  You can run this script repeatedly with different specs, and each run
%  will write one .mat file with everything needed to overlay IRFs later.
% ========================================================================

clear; clc; close all;

%% -----------------------------
% USER INPUTS (edit these)
%% -----------------------------
model_mod  = 'Model.mod';           % your main dynare file
% Shock definition
shock_name = 'eps_tau_news';        % e.g., 'eps_tau' or 'eps_tau_news'
shock_size = 0.01;                 % add to the shock at t0 (in sd-units if your shocks are in levels)

% GIRF settings
IRF_periods     = 40;
burnin          = 100;              % drop_periods
irf_replication = 2000;

% Which variables you want IRFs for (must be endo variables)
vars_to_save = {'y','c','i','X','e','L','b','pi','r', 'yB', 'yG', 'pB', 'yB'};
% Variable type map (edit once and keep stable)
%  - "level_ratio": percent deviation 100*(with/no - 1)
%  - "level_log":   100*(log(with)-log(no))  (use if you prefer log IRFs)
%  - "gross_rate":  annualized net rate diff in pp: 400*((gross-1)_with-(gross-1)_no)
%  - "gross_log":   annualized log diff: 400*log(gross_with/gross_no)
%  - "level_diff":  raw level difference (fallback)
var_type = containers.Map();
for k = 1:numel(vars_to_save)
    var_type(vars_to_save{k}) = 'level_log'; % default
end
var_type('pi') = 'gross_log';   % pi is gross inflation
var_type('r')  = 'gross_log';   % r is gross rate
var_type('e') = 'level_log';
% Some common preferences:
% var_type('L') = 'level_diff';   % if L is already in levels around SS and you want diffs
% var_type('b') = 'level_ratio';  % if b is level, percent deviation is ok



spec_name  = 'Standard_Rule';     
% Taylor rule parameters you want to impose
phipi_val = 1.1;
phiy_val  = 0.15;
phie_val  = 0.0;

%% -----------------------------
% Build a temporary .mod with imposed Taylor params and solve it
%% -----------------------------
base_code = fileread(model_mod);

% Create a temporary mod that overrides phipi/phiy/phie and forces order=2 pruning with no Dynare IRF
create_mod_file_for_params_and_solution(base_code, phipi_val, phiy_val, phie_val);

% Run dynare
% IMPORTANT: do not clear global objects so we can use M_, oo_, options_
evalc('dynare Model_tmp_girf noclearall nolog nograph;');

%% -----------------------------
% Compute GIRFs using helper function below
%% -----------------------------
% girf = compute_girf_commonshocks( ...
%     shock_name, shock_size, burnin, IRF_periods, irf_replication, ...
%     vars_to_save, var_type);

girf = compute_girf_objectA( ...
    shock_name, shock_size, burnin, IRF_periods, irf_replication, ...
    vars_to_save, var_type);


%% -----------------------------
% Save everything you need for later overlays
%% -----------------------------
out = struct();
out.spec_name = spec_name;
out.model_mod = model_mod;

out.params.phipi = phipi_val;
out.params.phiy  = phiy_val;
out.params.phie  = phie_val;

out.shock.name = shock_name;
out.shock.size = shock_size;

out.settings.IRF_periods     = IRF_periods;
out.settings.burnin          = burnin;
out.settings.irf_replication = irf_replication;

out.vars = vars_to_save;
out.type = var_type;

out.t    = girf.t;
out.mean = girf.mean;
out.p16  = girf.p16;
out.p84  = girf.p84;

out.ss   = girf.ss;      % deterministic steady state from oo_.dr.ys
out.meta = girf.meta;    % indices, etc.

save(['GIRF_' spec_name '.mat'], 'out');

fprintf('\nSaved: %s\n', ['GIRF_' spec_name '.mat']);




spec_name  = 'Welfare_Optimal';     
% Taylor rule parameters you want to impose
phipi_val = 1.5;
phiy_val  = 0.125;
phie_val  = 0.05;

%% -----------------------------
% Build a temporary .mod with imposed Taylor params and solve it
%% -----------------------------
base_code = fileread(model_mod);

% Create a temporary mod that overrides phipi/phiy/phie and forces order=2 pruning with no Dynare IRF
create_mod_file_for_params_and_solution(base_code, phipi_val, phiy_val, phie_val);

% Run dynare
% IMPORTANT: do not clear global objects so we can use M_, oo_, options_
evalc('dynare Model_tmp_girf noclearall nolog nograph;');

%% -----------------------------
% Compute GIRFs using helper function below
%% -----------------------------
% girf = compute_girf_commonshocks( ...
%     shock_name, shock_size, burnin, IRF_periods, irf_replication, ...
%     vars_to_save, var_type);

girf = compute_girf_objectA( ...
    shock_name, shock_size, burnin, IRF_periods, irf_replication, ...
    vars_to_save, var_type);


%% -----------------------------
% Save everything you need for later overlays
%% -----------------------------
out = struct();
out.spec_name = spec_name;
out.model_mod = model_mod;

out.params.phipi = phipi_val;
out.params.phiy  = phiy_val;
out.params.phie  = phie_val;

out.shock.name = shock_name;
out.shock.size = shock_size;

out.settings.IRF_periods     = IRF_periods;
out.settings.burnin          = burnin;
out.settings.irf_replication = irf_replication;

out.vars = vars_to_save;
out.type = var_type;

out.t    = girf.t;
out.mean = girf.mean;
out.p16  = girf.p16;
out.p84  = girf.p84;

out.ss   = girf.ss;      % deterministic steady state from oo_.dr.ys
out.meta = girf.meta;    % indices, etc.

save(['GIRF_' spec_name '.mat'], 'out');

fprintf('\nSaved: %s\n', ['GIRF_' spec_name '.mat']);



%% ========================================================================
%  HELPER FUNCTIONS
% ========================================================================

function create_mod_file_for_params_and_solution(base_code, phipi_val, phiy_val, phie_val)
    new_code = base_code;

    % Override parameters right after 'load par_ce;' if present
    override_str = [...
        'load par_ce;' char(10) ...
        sprintf('phipi = %.8f;', phipi_val) char(10) ...
        sprintf('phiy = %.8f;',  phiy_val)  char(10) ...
        sprintf('phie = %.8f;',  phie_val)];

    if ~isempty(regexp(new_code, 'load par_ce;', 'once'))
        new_code = regexprep(new_code, 'load par_ce;', override_str);
    else
        % If your mod doesn't have load par_ce; place overrides at top as fallback
        new_code = [sprintf('phipi = %.8f;\nphiy = %.8f;\nphie = %.8f;\n\n', phipi_val, phiy_val, phie_val), new_code];
    end

    % Ensure we solve the model with order=2 pruning but do NOT let Dynare compute its own IRFs
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', ...
        'stoch_simul(order=2, pruning, irf=0, periods=0, nograph);');

    fid = fopen('Model_tmp_girf.mod', 'w');
    fprintf(fid, '%s', new_code);
    fclose(fid);
end


function girf = compute_girf_commonshocks(shock_name, shock_size, burnin, IRF_periods, nreps, vars_to_save, var_type)
    global M_ oo_ options_

    % --- indices
    n_vars = numel(vars_to_save);
    var_pos = nan(n_vars,1);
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

    % --- build Cholesky only over non-zero-variance exos
    i_exo_var = setdiff(1:M_.exo_nbr, find(diag(M_.Sigma_e) == 0));
    nxs = length(i_exo_var);
    chol_S = chol(M_.Sigma_e(i_exo_var, i_exo_var), 'lower');

    % --- storage (store transformed IRFs)
    IRF_mat = NaN(n_vars, IRF_periods, nreps);

    % start from deterministic steady state, burn in gets you to ergodic draw
    starting_point = oo_.dr.ys;

    % For slicing simult_ output
    maxlag = M_.maximum_lag;
    start_col = maxlag + burnin + 1;
    end_col   = start_col + IRF_periods - 1;

    % horizon in the shock matrices (need burnin + IRF_periods)
    T = burnin + IRF_periods;

    shocks_baseline = zeros(T, M_.exo_nbr);
    shocks_impulse  = zeros(T, M_.exo_nbr);

    % deterministic impulse vector
    impulse_vec = zeros(1, M_.exo_nbr);
    impulse_vec(shock_pos) = shock_size;

    for rep = 1:nreps
        rng(rep);

        % Draw baseline shocks for the non-zero variance processes
        shocks_baseline(:,:) = 0;
        shocks_baseline(:, i_exo_var) = randn(T, nxs) * chol_S';

        shocks_impulse = shocks_baseline;
        shocks_impulse(burnin + 1, :) = shocks_impulse(burnin + 1, :) + impulse_vec;

        y_base  = simult_(M_, options_, starting_point, oo_.dr, shocks_baseline, options_.order);
        y_shock = simult_(M_, options_, starting_point, oo_.dr, shocks_impulse,  options_.order);

        % Extract the IRF window
        base_win  = y_base(:,  start_col:end_col);
        shock_win = y_shock(:, start_col:end_col);

        assert(all(shocks_base(burnin+1:end,:)==0,'all'))
assert(all(shocks_imp(burnin+2:end,:)==0,'all'))


        for j = 1:n_vars
            vname = vars_to_save{j};
            tp = var_type(vname);

            b = base_win(var_pos(j), :)';
            s = shock_win(var_pos(j), :)';

            if strcmp(tp, 'level_ratio')
                IRF_mat(j,:,rep) = 100 * (s ./ b - 1);

            elseif strcmp(tp, 'level_log')
                IRF_mat(j,:,rep) = 100 * (log(s) - log(b));

            elseif strcmp(tp, 'gross_rate')
                IRF_mat(j,:,rep) = 400 * ((s - 1) - (b - 1));

            elseif strcmp(tp, 'gross_log')
                IRF_mat(j,:,rep) = 400 * log(s ./ b);

            elseif strcmp(tp, 'level_diff')
                IRF_mat(j,:,rep) = (s - b);

            else
                % fallback
                IRF_mat(j,:,rep) = (s - b);
            end
        end
    end

    % Mean + 16-84 pointwise bands
    girf.t    = (1:IRF_periods)';                  % horizon index
    girf.mean = squeeze(mean(IRF_mat, 3))';         % [IRF_periods x n_vars]
    girf.p16  = squeeze(mean(IRF_mat, 3))'; 
    girf.p84  = squeeze(mean(IRF_mat, 3))'; 
    girf.p16  = squeeze(prctile(IRF_mat, 16, 3))';
    girf.p84  = squeeze(prctile(IRF_mat, 84, 3))';

    % Store SS levels for reference
    ss = struct();
    ys = oo_.dr.ys;
    for j = 1:n_vars
        ss.(vars_to_save{j}) = ys(var_pos(j));
    end
    girf.ss = ss;

    girf.meta.var_pos   = var_pos;
    girf.meta.shock_pos = shock_pos;
end


function girf = compute_girf_objectA(shock_name, shock_size, burnin, IRF_periods, nreps, vars_to_save, var_type)
% =========================================================================
%  OBJECT A GIRF:
%   - Long burn-in to draw initial state from ergodic distribution
%   - Random shocks ONLY during burn-in (t=1..burnin)
%   - IRF window shocks shut down (t=burnin+1..burnin+IRF_periods are zero)
%   - Baseline and impulse share identical burn-in history
%   - Impulse differs ONLY at t0 = burnin+1 for shock_name
%   - Bands reflect variation in initial ergodic state only
% =========================================================================

    global M_ oo_ options_

    % ----------------------------
    % Indices for requested endos
    % ----------------------------
    n_vars = numel(vars_to_save);
    var_pos = nan(n_vars, 1);
    for j = 1:n_vars
        idx = strmatch(vars_to_save{j}, M_.endo_names, 'exact');
        if isempty(idx)
            error('Endogenous variable not found: %s', vars_to_save{j});
        end
        var_pos(j) = idx;
    end

    % ----------------------------
    % Shock index
    % ----------------------------
    shock_pos = strmatch(shock_name, M_.exo_names, 'exact');
    if isempty(shock_pos)
        error('Exogenous shock not found: %s', shock_name);
    end

    % ----------------------------
    % Exogenous covariance handling
    % ----------------------------
    exo_var = diag(M_.Sigma_e);
    i_exo_var = find(exo_var > 0);  % keep only shocks with positive variance
    nxs = numel(i_exo_var);

    % Use lower Cholesky so that (Z*chol_S) has covariance Sigma
    chol_S = chol(M_.Sigma_e(i_exo_var, i_exo_var), 'lower');

    % ----------------------------
    % Storage
    % ----------------------------
    IRF_mat = NaN(n_vars, IRF_periods, nreps);

    % Start from deterministic steady state; burn-in generates ergodic draw
    starting_point = oo_.dr.ys;

    % simult_ output indexing
    maxlag    = M_.maximum_lag;
    start_col = maxlag + burnin + 1;
    end_col   = start_col + IRF_periods - 1;

    % Total time in shock matrices
    T = burnin + IRF_periods;

    % Numeric tolerance for sanity checks
    tol = 1e-12;

    % ----------------------------
    % Main loop
    % ----------------------------
    for rep = 1:nreps
        rng(rep);

        % Rebuild shocks from scratch every rep
        shocks_base = zeros(T, M_.exo_nbr);
        shocks_imp  = zeros(T, M_.exo_nbr);

        % 1) Random shocks only in burn-in
        % Draw N(0, Sigma) for t=1..burnin on the nonzero-variance exos
        Z = randn(burnin, nxs);
        shocks_base(1:burnin, i_exo_var) = Z * chol_S;  % IMPORTANT: chol_S (not chol_S')

        % 2) Copy burn-in history into impulse run
        shocks_imp(1:burnin, :) = shocks_base(1:burnin, :);

        % 3) Deterministic impulse only at t0 = burnin+1
        shocks_imp(burnin+1, shock_pos) = shocks_imp(burnin+1, shock_pos) + shock_size;

        % ----------------------------
        % Sanity checks: Object A
        % ----------------------------

        % Baseline must have zero shocks in IRF window
        if any(abs(shocks_base(burnin+1:end, :)) > tol, 'all')
            error('Object A violated: baseline has nonzero shocks in IRF window.');
        end

        % Impulse must differ only at (t0, shock_pos)
        diff_all = shocks_imp - shocks_base;

        % Outside t0, everything must match
        diff_all(burnin+1, shock_pos) = 0; % ignore the intended impulse
        if any(abs(diff_all) > tol, 'all')
            error('Object A violated: impulse differs beyond the t0 impulse.');
        end

        % Also check the impulse size exactly
        if abs(shocks_imp(burnin+1, shock_pos) - shock_size) > tol
            % Note: baseline t0 is zero by construction
            error('Object A violated: t0 impulse size mismatch.');
        end

        % ----------------------------
        % Simulate paths
        % ----------------------------
        y_base  = simult_(M_, options_, starting_point, oo_.dr, shocks_base, options_.order);
        y_shock = simult_(M_, options_, starting_point, oo_.dr, shocks_imp,  options_.order);

        base_win  = y_base(:,  start_col:end_col);
        shock_win = y_shock(:, start_col:end_col);

        % ----------------------------
        % Transform units
        % ----------------------------
        for j = 1:n_vars
            vname = vars_to_save{j};
            tp = var_type(vname);

            b = base_win(var_pos(j), :)';
            s = shock_win(var_pos(j), :)';

            switch tp
                case 'level_ratio'
                    IRF_mat(j, :, rep) = 100 * (s ./ b - 1);

                case 'level_log'
                    % guard against non-positive values
                    if any(b <= 0) || any(s <= 0)
                        error('level_log requested for %s but path has non-positive values.', vname);
                    end
                    IRF_mat(j, :, rep) = 100 * (log(s) - log(b));

                case 'gross_rate'
                    IRF_mat(j, :, rep) = 400 * ((s - 1) - (b - 1));

                case 'gross_log'
                    if any(b <= 0) || any(s <= 0)
                        error('gross_log requested for %s but gross path has non-positive values.', vname);
                    end
                    IRF_mat(j, :, rep) = 400 * log(s ./ b);

                case 'level_diff'
                    IRF_mat(j, :, rep) = (s - b);

                otherwise
                    error('Unknown var_type for %s: %s', vname, tp);
            end
        end
    end

    % ----------------------------
    % Output struct: [IRF_periods x n_vars]
    % ----------------------------
    girf.t    = (0:IRF_periods-1)';
    IRF_mean = squeeze(mean(IRF_mat, 3))';                % [T x n_vars]
    IRF_sd   = squeeze(std(IRF_mat, 0, 3))';              % cross-state dispersion
    IRF_se   = IRF_sd / sqrt(nreps);                      % MC SE of the mean

    girf.mean = IRF_mean;
    girf.p16  = squeeze(prctile(IRF_mat, 25, 3))';
    girf.p84  = squeeze(prctile(IRF_mat, 75, 3))';

    % "tight" band for the mean (roughly 68% around mean)
    girf.p16 = IRF_mean - 1.645*IRF_se;
    girf.p84 = IRF_mean + 1.645*IRF_se;

    %girf.mean = squeeze(mean(IRF_mat, 3))';
    %girf.p16  = squeeze(prctile(IRF_mat, 33, 3))';
    %girf.p84  = squeeze(prctile(IRF_mat, 66, 3))';

    % deterministic SS levels for reference
    ss = struct();
    ys = oo_.dr.ys;
    for j = 1:n_vars
        ss.(vars_to_save{j}) = ys(var_pos(j));
    end
    girf.ss = ss;

    girf.meta.var_pos   = var_pos;
    girf.meta.shock_pos = shock_pos;
    girf.meta.object    = 'A: random shocks only in burn-in; IRF window shut down';
end
