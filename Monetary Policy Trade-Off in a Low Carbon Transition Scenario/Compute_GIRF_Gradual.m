%% ========================================================================
%  GIRF GENERATOR: 5 RULES (Including Traditional Benchmark)
%  =======================================================================
clear; clc; close all;

%% -----------------------------
% 1. GENERAL SETTINGS
% -----------------------------
model_mod  = 'Model.mod';           
shock_name = 'eps_tau_news';        % 'eps_tau' (Surprise) or 'eps_tau_news' (Anticipated)
shock_size = 0.01;                  
IRF_periods     = 40;
burnin          = 200;              
irf_replication = 2000;             

% Variables to save
vars_to_save = {'y','c','i','X','e','L','b','pi','r', 'yB', 'yG', 'pB', 'qB', 'qG', 'n', 'lev', 'spB', 'spG'};

% Variable transformations - CORRECTED AND COMPLETE
var_type = containers.Map();

% Standard percent deviations (always positive)
var_type('y')   = 'level_pct_ss';
var_type('c')   = 'level_pct_ss';
var_type('i')   = 'level_pct_ss';
var_type('yB')  = 'level_pct_ss';
var_type('yG')  = 'level_pct_ss';
var_type('pB')  = 'level_pct_ss';
var_type('qB')  = 'level_pct_ss';
var_type('qG')  = 'level_pct_ss';
var_type('n')   = 'level_pct_ss';
var_type('lev') = 'level_pct_ss';
var_type('L')   = 'level_pct_ss'; 
var_type('b')   = 'level_pct_ss';   

% Gross rates (pi and r are stored as gross rates like 1.005)
var_type('pi')  = 'gross_log';
var_type('r')   = 'gross_log';

% SPREADS: These are NET rates (like 0.005), NOT gross rates!
var_type('spB') = 'spread_ann';
var_type('spG') = 'spread_ann';

% Variables that can be negative or approach zero
var_type('e')   = 'level_pct_ss';
var_type('X')   = 'level_pct_ss';

%% -----------------------------
% 2. DEFINE THE 5 RULES
% -----------------------------
scenarios = struct();

% --- 1. Standard Rule (Max Welfare) ---
scenarios(1).name  = 'GIRF_Standard_Welfare';
scenarios(1).phipi = 1.10;  
scenarios(1).phiy  = 0.15;  
scenarios(1).phie  = 0.00;  

% --- 2. Standard Rule (Min CB Loss) ---
scenarios(2).name  = 'GIRF_Standard_CBLoss';
scenarios(2).phipi = 1.10;  
scenarios(2).phiy  = 0.10;  
scenarios(2).phie  = 0.00;  

% --- 3. Augmented Rule (Max Welfare) ---
scenarios(3).name  = 'GIRF_Augmented_Welfare';
scenarios(3).phipi = 1.10;  
scenarios(3).phiy  = 0.30;  
scenarios(3).phie  = 0.075; 

% --- 4. Augmented Rule (Min CB Loss) ---
scenarios(4).name  = 'GIRF_Augmented_CBLoss';
scenarios(4).phipi = 1.40;  
scenarios(4).phiy  = 0.15;  
scenarios(4).phie  = 0.025; 

% --- 5. Traditional Benchmark (Smets & Wouters 2007) ---
scenarios(5).name  = 'GIRF_Traditional_SW';
scenarios(5).phipi = 2.00;  % Strong inflation response
scenarios(5).phiy  = 0.08;  % Weak output response
scenarios(5).phie  = 0.00;  % No green mandate

%% -----------------------------
% 3. EXECUTION LOOP
% -----------------------------
% Read base model once
base_code = fileread(model_mod);
fprintf('Starting GIRF computation for %d scenarios...\n', length(scenarios));

for k = 1:length(scenarios)
    spec = scenarios(k);
    fprintf('\n========================================\n');
    fprintf('Running Scenario %d/%d: %s\n', k, length(scenarios), spec.name);
    fprintf('Params: phi_pi=%.2f, phi_y=%.3f, phi_e=%.3f\n', spec.phipi, spec.phiy, spec.phie);
    fprintf('========================================\n');
    
    % A. Create temporary .mod file
    create_mod_file_for_params_and_solution(base_code, spec.phipi, spec.phiy, spec.phie);
    
    % B. Run Dynare (Solve Policy Function)
    evalc('dynare Model_tmp_girf noclearall nolog nograph;');
    
    % C. Compute GIRF (Object A)
    girf = compute_girf_objectA( ...
        shock_name, shock_size, burnin, IRF_periods, irf_replication, ...
        vars_to_save, var_type);
    
    % D. Package Data
    out = struct();
    out.spec_name = spec.name;
    out.model_mod = model_mod;
    out.params.phipi = spec.phipi;
    out.params.phiy  = spec.phiy;
    out.params.phie  = spec.phie;
    out.shock.name   = shock_name;
    out.shock.size   = shock_size;
    out.settings.IRF_periods     = IRF_periods;
    out.settings.burnin          = burnin;
    out.settings.irf_replication = irf_replication;
    out.vars = vars_to_save;
    out.type = var_type;
    out.t    = girf.t;
    out.mean = girf.mean;
    out.p16  = girf.p16;
    out.p84  = girf.p84;
    out.ss   = girf.ss;
    out.meta = girf.meta;
    
    % E. Save .mat file
    filename = [spec.name '.mat'];
    save(filename, 'out');
    fprintf('Saved: %s\n', filename);
end
fprintf('\nAll scenarios completed successfully.\n');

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
        new_code = [sprintf('phipi = %.8f;\nphiy = %.8f;\nphie = %.8f;\n\n', phipi_val, phiy_val, phie_val), new_code];
    end
    
    % Remove existing stoch_simul and add pruning
    new_code = regexprep(new_code, 'stoch_simul[^;]*;', '');
    new_code = [new_code char(10) 'stoch_simul(order=2, pruning, irf=0, periods=0, nograph);'];
    
    fid = fopen('Model_tmp_girf.mod', 'w');
    fprintf(fid, '%s', new_code);
    fclose(fid);
end

function girf = compute_girf_objectA(shock_name, shock_size, burnin, IRF_periods, nreps, vars_to_save, var_type)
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
    
    % --- Covariance
    exo_var = diag(M_.Sigma_e);
    i_exo_var = find(exo_var > 0); 
    nxs = numel(i_exo_var);
    chol_S = chol(M_.Sigma_e(i_exo_var, i_exo_var), 'lower');
    
    % --- Storage
    IRF_mat = NaN(n_vars, IRF_periods, nreps);
    starting_point = oo_.dr.ys;
    ys = oo_.dr.ys;
    
    % Simulation Settings
    maxlag    = M_.maximum_lag;
    start_col = maxlag + burnin + 1;
    end_col   = start_col + IRF_periods - 1;
    T = burnin + IRF_periods;
    
    for rep = 1:nreps
        rng(rep);
        
        % 1. Baseline Shocks
        shocks_base = zeros(T, M_.exo_nbr);
        Z = randn(burnin, nxs);
        shocks_base(1:burnin, i_exo_var) = Z * chol_S'; 
        
        % 2. Impulse Shocks
        shocks_imp = shocks_base;
        shocks_imp(burnin+1, shock_pos) = shocks_imp(burnin+1, shock_pos) + shock_size;
        
        % 3. Simulate
        y_base  = simult_(M_, options_, starting_point, oo_.dr, shocks_base, options_.order);
        y_shock = simult_(M_, options_, starting_point, oo_.dr, shocks_imp,  options_.order);
        
        % 4. Extract
        base_win  = y_base(:,  start_col:end_col);
        shock_win = y_shock(:, start_col:end_col);
        
        % 5. Transform
        for j = 1:n_vars
            vname = vars_to_save{j};
            tp = var_type(vname);
            b = base_win(var_pos(j), :)';
            s = shock_win(var_pos(j), :)';
            ss_val = ys(var_pos(j));
            
            IRF_mat(j, :, rep) = robust_transform(b, s, ss_val, tp, vname);
        end
    end
    
    % --- Statistics
    IRF_mat = real(IRF_mat);
    girf.t    = (0:IRF_periods-1)';
    girf.mean = squeeze(mean(IRF_mat, 3))';
    girf.p16  = squeeze(prctile(IRF_mat, 16, 3))';
    girf.p84  = squeeze(prctile(IRF_mat, 84, 3))';
    
    ss = struct();
    for j = 1:n_vars
        ss.(vars_to_save{j}) = ys(var_pos(j));
    end
    girf.ss = ss;
    girf.meta.var_pos = var_pos;
end

function irf_val = robust_transform(b, s, ss_val, transform_type, vname)
    T = length(b);
    irf_val = zeros(T, 1);
    tol = 1e-10;
    
    switch transform_type
        case 'level_log'
            for t = 1:T
                if b(t) > tol && s(t) > tol
                    irf_val(t) = 100 * (log(s(t)) - log(b(t)));
                else
                    irf_val(t) = 100 * (s(t) - b(t));
                end
            end
        case 'gross_log'
            for t = 1:T
                if b(t) > tol && s(t) > tol
                    irf_val(t) = 400 * log(s(t) / b(t));
                else
                    irf_val(t) = 400 * (s(t) - b(t));
                end
            end
        case 'spread_ann'
            irf_val = 400 * (s - b);
        case 'level_pct_ss'
            if abs(ss_val) > tol
                irf_val = 100 * (s - b) / abs(ss_val);
            else
                irf_val = 100 * (s - b);
            end
        otherwise
            irf_val = s - b;
    end
    irf_val = real(irf_val);
end