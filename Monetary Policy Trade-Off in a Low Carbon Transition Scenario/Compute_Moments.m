%% ============================================================
%  Business-cycle moments validation (Order=1, quarterly)
%  Variables: y c i L pi r
%  Uses linear decision rules from Dynare: oo_.dr.ghx, oo_.dr.ghu
% ============================================================
%% Setup
run Parameters.m
run ComputeSS_with_abatement.m
dynare Model_moments.mod

%% ============================================================

clearvars -except M_ oo_ options_ % keep Dynare objects if already loaded
clc;

%% ---------------- USER SETTINGS ----------------
lambda = 1600;     % HP filter quarterly
Tdata  = 260;      % number of quarters used to compute moments
burn   = 200;      % burn-in
Nsim   = 10000;      % Monte Carlo replications

% ---- IMPORTANT: choose how to interpret model pi and r ----
% pi_mode:
%   'gross' -> model pi is gross inflation (Pi ~ 1). Use log(pi).
%   'log'   -> model pi already equals ln(P_t/P_{t-1}) (or close). Use pi as is.
%   'auto'  -> try to infer (works most of the time)
pi_mode = 'auto';

% r_mode:
%   'gross' -> model r is gross nominal rate (R ~ 1). Use (r-1).
%   'net'   -> model r already net quarterly rate in decimals (around 0.01). Use r as is.
%   'auto'  -> try to infer
r_mode = 'auto';

% Variable names in your Dynare model
vY  = 'y';
vC  = 'c';
vI  = 'i';
vL  = 'L';
vPI = 'pi';
vR  = 'r';

%% ---------------- CHECK DYNARE OBJECTS ----------------
assert(exist('M_','var')==1 && exist('oo_','var')==1, ...
    'Run Dynare first (order=1) so M_ and oo_ exist in the workspace.');

% Endogenous name list
endo_names = cellstr(M_.endo_names);
geti = @(v) find(strcmp(strtrim(endo_names), v), 1);

iy  = geti(vY);  ic  = geti(vC);  ii  = geti(vI);
iL  = geti(vL);  ipi = geti(vPI); ir  = geti(vR);

assert(~isempty(iy) && ~isempty(ic) && ~isempty(ii) && ~isempty(iL) && ~isempty(ipi) && ~isempty(ir), ...
    'Could not find one of {y,c,i,L,pi,r} in M_.endo_names. Check your Dynare variable names.');

% Decision rules
dr = oo_.dr;
assert(isfield(dr,'ghx') && isfield(dr,'ghu'), ...
    'Dynare decision rules not found (oo_.dr.ghx/ghu). Make sure you solved with order=1.');

ghx = dr.ghx;
ghu = dr.ghu;

% Ordering used by Dynare in dr (order_var)
ov = dr.order_var(:);
nendo_ov = numel(ov);

% Steady state in that ordering
ss_full = oo_.steady_state(:);
ss_ov   = ss_full(ov);

% State vector indices (original endo indices)
state_var = dr.state_var(:);

% Positions of states within ov ordering
state_pos = arrayfun(@(j) find(ov==j,1), state_var);
ss_x      = ss_ov(state_pos);
nstates   = numel(state_pos);

% Exogenous shocks
nexo  = M_.exo_nbr;
Sigma = M_.Sigma_e;
assert(nexo > 0, 'No exogenous shocks (M_.exo_nbr=0). Cannot simulate.');

% Cholesky for shocks
Sigma = (Sigma + Sigma')/2;
Cchol = chol(Sigma + 1e-14*eye(size(Sigma)), 'lower');

Ttot = burn + Tdata;

%% ---------------- MOMENT NAMES (MATCH STATA OUTPUT) ----------------
var_labels = {'y_cycle','c_cycle','i_cycle','h_cycle','pi_cycle','r_cycle'};

% Store moments for each variable: Std_Dev, Rel_SD, AR(1), Corr_with_Y
% dims: Nsim x 6 x 4
MOM = nan(Nsim, 6, 4);

%% ---------------- MONTE CARLO SIMULATION ----------------
for s = 1:Nsim
    % Initialize at steady state
    x_prev = ss_x;

    % Store series in original endo ordering (only keep what we need)
    Y = nan(M_.endo_nbr, Ttot);

    for t = 1:Ttot
        eps_t = Cchol * randn(nexo,1);

        % Linear solution: y_ov = ss_ov + ghx*(x-ss_x) + ghu*eps
        y_ov_t = ss_ov + ghx*(x_prev - ss_x) + ghu*eps_t;

        % Map back to full endo vector
        y_full = nan(M_.endo_nbr,1);
        y_full(ov) = y_ov_t;

        Y(:,t) = y_full;

        % Update states
        x_prev = y_ov_t(state_pos);
    end

    % Drop burn-in
    Y = Y(:, burn+1:end);

    % Extract simulated series (Tdata x 1)
    y  = Y(iy ,:)'; 
    c  = Y(ic ,:)';
    i  = Y(ii ,:)';
    L  = Y(iL ,:)';
    pi = Y(ipi,:)';
    r  = Y(ir ,:)';

    % ---- Construct cycles exactly like your Stata code ----
    y_cycle = hp_cycle(log_safe(y), lambda);
    c_cycle = hp_cycle(log_safe(c), lambda);
    i_cycle = hp_cycle(log_safe(i), lambda);
    h_cycle = hp_cycle(log_safe(L), lambda);

    pi_cycle = demean_pi(pi, pi_mode);
    r_cycle  = demean_r(r, r_mode);

    % Bundle
    X = [y_cycle, c_cycle, i_cycle, h_cycle, pi_cycle, r_cycle];

    % Compute moments (Std Dev, Rel SD, AR1, Corr with y_cycle)
    sd_y = std(X(:,1));

    for j = 1:6
        xj = X(:,j);

        MOM(s,j,1) = std(xj);                 % Std Dev
        MOM(s,j,2) = std(xj) / sd_y;          % Rel SD
        MOM(s,j,3) = corr(xj(2:end), xj(1:end-1));  % AR(1)
        MOM(s,j,4) = corr(xj, X(:,1));        % Corr with Y
    end
end

%% ---------------- SUMMARIZE ACROSS SIMULATIONS ----------------
meanM = squeeze(mean(MOM,1,'omitnan'));   % 6 x 4
p05M  = squeeze(prctile(MOM,5,1));        % 6 x 4
p95M  = squeeze(prctile(MOM,95,1));       % 6 x 4

% Present as tables like Stata
colnames = {'Std_Dev','Rel_SD','AR(1)','Corr_with_Y'};

T_mean = array2table(meanM, 'VariableNames', colnames, 'RowNames', var_labels);
T_p05  = array2table(p05M,  'VariableNames', colnames, 'RowNames', var_labels);
T_p95  = array2table(p95M,  'VariableNames', colnames, 'RowNames', var_labels);

disp('================ MODEL MOMENTS (MEAN across simulations) ================');
disp(T_mean);
disp('================ MODEL MOMENTS (5th percentile) ========================');
disp(T_p05);
disp('================ MODEL MOMENTS (95th percentile) =======================');
disp(T_p95);

%% ---------------- OPTIONAL: COMPARE TO YOUR EMPIRICAL MOMENTS ----------------
% Paste your empirical moments here (from Stata):
emp = [
    0.014864359  1.000000000  0.766372384  1.000000000  % y_cycle
    0.013506953  0.908680517  0.727174930  0.876458562  % c_cycle
    0.062582800  4.210259033  0.808066621  0.874226520  % i_cycle
    0.020290293  1.365029826  0.805311046  0.859960311  % h_cycle
    0.005815251  0.391221115  0.874432740  0.145436044  % pi_cycle
    0.009080248  0.610873865  0.971392244  0.173215262  % r_cycle
];

T_emp = array2table(emp, 'VariableNames', colnames, 'RowNames', var_labels);

% Combine: Empirical, ModelMean, ModelP05, ModelP95
combined = table();
combined.Variable = var_labels';
for k = 1:4
    combined.(['Emp_' colnames{k}])      = T_emp{:,k};
    combined.(['ModelMean_' colnames{k}])= T_mean{:,k};
    combined.(['ModelP05_' colnames{k}]) = T_p05{:,k};
    combined.(['ModelP95_' colnames{k}]) = T_p95{:,k};
end

disp('================ EMPIRICAL vs MODEL (Mean + bands) =====================');
disp(combined);

%% ======================= LOCAL FUNCTIONS =========================

function xlog = log_safe(x)
% log with guard: if any values <=0 (should not happen in well-posed DSGE),
% shift minimally to avoid NaNs.
    x = x(:);
    if any(x <= 0)
        % shift up by a tiny amount relative to median
        shift = abs(min(x)) + 1e-12 + 0.01*abs(median(x(~isnan(x))));
        x = x + shift;
    end
    xlog = log(x);
end

function cyc = hp_cycle(x, lambda)
% HP filter cycle component without toolboxes.
    x = x(:);
    T = length(x);
    if T < 5
        cyc = x - mean(x);
        return;
    end
    e = ones(T,1);
    D = spdiags([e -2*e e], 0:2, T-2, T);
    trend = (speye(T) + lambda*(D'*D)) \ x;
    cyc = x - trend;
end

function pi_cycle = demean_pi(pi, mode)
% Match Stata:
%   pi = ln(P_t / P_{t-1})  (quarterly)
%   pi_cycle = pi - mean(pi)
    pi = pi(:);

    if strcmpi(mode,'auto')
        % If mean close to 1, treat as gross inflation Pi and take log
        if abs(mean(pi) - 1) < 0.2
            mode = 'gross';
        else
            mode = 'log';
        end
    end

    switch lower(mode)
        case 'gross'
            pi_q = log(pi);
        case 'log'
            pi_q = pi;
        otherwise
            error('pi_mode must be gross, log, or auto.');
    end

    pi_cycle = pi_q - mean(pi_q);
end

function r_cycle = demean_r(r, mode)
% Match Stata:
%   r = (FEDFUNDS/100)/4  (quarterly net rate in decimals)
%   r_cycle = r - mean(r)
    r = r(:);

    if strcmpi(mode,'auto')
        % If mean close to 1, treat as gross rate and convert to net
        if abs(mean(r) - 1) < 0.2
            mode = 'gross';
        else
            mode = 'net';
        end
    end

    switch lower(mode)
        case 'gross'
            r_q = (r - 1);  % net quarterly in decimals
        case 'net'
            r_q = r;        % already net quarterly in decimals
        otherwise
            error('r_mode must be gross, net, or auto.');
    end

    r_cycle = r_q - mean(r_q);
end
