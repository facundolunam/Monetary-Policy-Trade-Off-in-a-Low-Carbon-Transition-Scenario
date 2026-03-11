%% Facundo Luna (2025)
%% Compute steady states values for scenario WITH Carbon Tax and Abatement
% This version: January 2026 - Updated to include optimal abatement

%% Additional Parameters
psi = 0;
tau = tau_ss;      % Carbon tax level
options = optimoptions('fsolve', 'MaxFunEvals', 300000, 'MaxIter', 30000, ...
                       'TolFun', 1e-15, 'TolX', 1e-15, 'Display', 'iter');

% Try loading previous solution, otherwise use default
try
    load x0
    fprintf('Loaded initial guess from x0.mat\n');
catch
    % Default initial guess: [y, pB, k, c]
    x0 = [1.0, 0.8, 8.0, 0.6];
    fprintf('Using default initial guess\n');
end

%% Solve for steady state
fprintf('\nSolving for steady state with abatement...\n');
x = fsolve(@(xx) find_ss_ab(xx, alfa, omega, delta, csi, rkB, rkG, pI, A, G, KG, pl, tau, ps, theta1, theta2), x0, options);

% Check convergence
F_final = find_ss_ab(x, alfa, omega, delta, csi, rkB, rkG, pI, A, G, KG, pl, tau, ps, theta1, theta2);
fprintf('\nFinal residuals: [%.2e, %.2e, %.2e]\n', F_final(1), F_final(2), F_final(3));
if max(abs(F_final)) > 1e-6
    warning('Steady state may not have converged! Max residual: %.2e', max(abs(F_final)));
end

y = x(1);
pB = x(2);
k = x(3);
c = x(4);

%% Compute other SS values
kG = KG * k;
kB = k - kG;

% Iteratively solve for yB (same as before)
yB = (rkB * kB) / (alfa * pB);
for i = 1:100
    % Now include abatement in the iteration
    ab_temp = (tau * yB^(-ps) / (theta1 * theta2))^(1/(theta2-1));
    ab_temp = max(0, min(1, ab_temp));  % Bound between 0 and 1
    yB_new = (rkB * kB) / (alfa * (pB - theta1*ab_temp^theta2 - tau*(1-ab_temp)*(1-ps)*yB^(-ps)));
    if abs(yB_new - yB) < 1e-20
        break;
    end
    yB = yB_new;
end

% Compute optimal abatement
ab = (tau * yB^(-ps) / (theta1 * theta2))^(1/(theta2-1));
ab = max(0, min(1, ab));  % Bound between 0 and 1

fprintf('Optimal abatement rate: ab = %.4f (%.2f%%)\n', ab, ab*100);

% Abatement cost
Z = theta1 * ab^theta2 * yB;

% Emissions (reduced by abatement)
e = (1 - ab) * yB^(1-ps);

fprintf('Emissions without abatement: %.4f\n', yB^(1-ps));
fprintf('Emissions with abatement:    %.4f\n', e);
fprintf('Emissions reduction:         %.2f%%\n', ab*100);

%% Rest of SS calculations
zeta = yB / ((pB/pI)^(-csi) * y);
pG = (1/(1-zeta) * (pI^(1-csi) - zeta*(pB^(1-csi))))^(1/(1-csi));
yG = (1-zeta) * (pG/pI)^(-csi) * y;   
Lb = (yB / (A * kB^alfa))^(1/(1-alfa));
Lg = (yG / (A * kG^alfa))^(1/(1-alfa));
iB = delta * kB;  % FIXED: was kG
iG = delta * kG;  % FIXED: was kB
i = iG + iB;                           
wG = (1-alfa) * pG * yG / Lg;
L = (Lb^(1+pl) + Lg^(1+pl))^(1/(1+pl));
g = G * y;

% Recompute c consistently with find_ss_ab.m (includes abatement cost Z)
c = y - i - g - Z;

% Brown wage from labor supply (must equal labor demand in equilibrium)
wB = (1-omega)/omega * c / ((1-L) * (Lb^(1+pl) + Lg^(1+pl))^(pl/(1+pl)) * Lb^(-pl));

% Check: Brown wage from labor demand (should equal wB above)
wB_demand = (1-alfa) * yB * (pB - theta1*ab^theta2 - tau*(1-ab)*(1-ps)*yB^(-ps)) / Lb;
fprintf('wB from labor supply:  %.6f\n', wB);
fprintf('wB from labor demand:  %.6f\n', wB_demand);
fprintf('Wage residual:         %.2e\n', abs(wB - wB_demand));

% Also check green wage
wG_supply = (1-omega)/omega * c / ((1-L) * (Lb^(1+pl) + Lg^(1+pl))^(pl/(1+pl)) * Lg^(-pl));
fprintf('wG from labor supply:  %.6f\n', wG_supply);
fprintf('wG from labor demand:  %.6f\n', wG);
fprintf('Green wage residual:   %.2e\n', abs(wG_supply - wG));

%% Bond market values
b = kB + kG;
bG = kG;
bB = kB;
n = b / lev;
levG = (kG) / (b/lev);

%% Environment
erow = RoW * e;
X = (e + erow) / deltax;
D1 = D1tilde * XGtC / X;
D2 = D2tilde * (XGtC/X)^2;
alpha0 = 1 / (X * (1 - D0 - D1*X - D2*X^2));

%% Save steady-state values
kss = k;
spss = sp;
rss = pi / betta;
levss = lev;
levGss = levG;
levBss = lev - levG;
bstar = levGss / levss;
kGss = kG;
Ass = A;
piss = pi;
yss = y;
yBss = yB;
pBss = pB;
Xss = X;
nuss = nu;
gss = g;
ess = e;
abss = ab;      % NEW: Save steady state abatement
Zss = Z;        % NEW: Save steady state abatement cost
sgss = bG / b;

x0 = x;

save par_ce betta alfa epsilon delta sig ies chi csi iota theta piss ps deltax D0 D1 D2 erow omega pl ...
     nuss yss yBss pBss zeta gss  kappaI phipi phiy rhor rhoa rho_xi kappaP A sgss kappaFG rho_tau rho_mp ...
     kss rss levss levGss levBss bstar kGss Ass spss ess rhoc alpha0 psi abss Zss theta1 theta2 tau_ss phie

save par_sp zeta g erow  
save x0 x0

%% Verification checks
fprintf('\n=== Verification ===\n');
check1 = y^((csi-1)/csi) - ((1-zeta)^(1/csi)*(yG)^((csi-1)/csi) + (zeta)^(1/csi)*(yB)^((csi-1)/csi));
fprintf('Output aggregator residual: %.2e\n', check1);

% Check abatement FOC
ab_foc_residual = tau * yB^(-ps) - theta1 * theta2 * ab^(theta2-1);
fprintf('Abatement FOC residual:     %.2e\n', ab_foc_residual);

% Check brown capital demand
rkB_implied = alfa * yB * (pB - theta1*ab^theta2 - tau*(1-ab)*(1-ps)*yB^(-ps)) / kB;
fprintf('rkB target:   %.6f\n', rkB);
fprintf('rkB implied:  %.6f\n', rkB_implied);
fprintf('rkB residual: %.2e\n', abs(rkB - rkB_implied));
