%% Facundo Luna (2025)
%% Function to compute steady states with optimal abatement
% This version: January 2026 - Fixed to ensure wage equilibrium

function [F] = find_ss_ab(x, alfa, omega, delta, csi, rkB, rkG, pI, A, G, KG, pl, tau, ps, theta1, theta2)

y = x(1);
pB = x(2);
k = x(3);
c = x(4);

kG = KG * k;
kB = k - kG;

% Iteratively solve for yB and ab jointly
yB = (rkB * kB) / (alfa * pB);  % Initial guess
ab = 0.1;  % Initial guess for abatement

for i = 1:1000
    % Compute optimal abatement for current yB
    ab_new = (tau * yB^(-ps) / (theta1 * theta2))^(1/(theta2-1));
    ab_new = max(1e-6, min(0.999, ab_new));  % Bound between 0 and 1
    
    % Update yB using brown capital demand with abatement
    % From: alfa * yB * (pB - theta1*ab^theta2 - tau*(1-ab)*(1-ps)*yB^(-ps)) = rkB * kB
    effective_price = pB - theta1*ab_new^theta2 - tau*(1-ab_new)*(1-ps)*yB^(-ps);
    
    if effective_price > 0
        yB_new = (rkB * kB) / (alfa * effective_price);
    else
        yB_new = yB;  % Keep current if effective price goes negative
    end
    
    if abs(yB_new - yB) < 1e-12 && abs(ab_new - ab) < 1e-12
        break;
    end
    yB = 0.5*yB + 0.5*yB_new;  % Damped update for stability
    ab = 0.5*ab + 0.5*ab_new;
end

% Final values
ab = (tau * yB^(-ps) / (theta1 * theta2))^(1/(theta2-1));

% Abatement cost
Z = theta1 * ab^theta2 * yB;

% Compute zeta (brown share) consistent with yB
zeta = yB / ((pB/pI)^(-csi) * y);

% Green price from CES aggregator
pG = (1/(1-zeta) * (pI^(1-csi) - zeta*(pB^(1-csi))))^(1/(1-csi));

% Green output
yG = (1-zeta) * (pG/pI)^(-csi) * y;   

% Labor inputs from production functions
Lb = (yB / (A * kB^alfa))^(1/(1-alfa));
Lg = (yG / (A * kG^alfa))^(1/(1-alfa));

% Investment (FIXED: was swapped in original)
iB = delta * kB;
iG = delta * kG;
i = iG + iB;                           

% Green wage from labor demand
wG = (1-alfa) * pG * yG / Lg;

% Aggregate labor
L = (Lb^(1+pl) + Lg^(1+pl))^(1/(1+pl));

% Government spending
g = G * y;

% Consumption from resource constraint (includes abatement cost Z)
c = y - i - g - Z;

% Brown wage from labor supply (equation 4)
wB_supply = (1-omega)/omega * c / ((1-L) * (Lb^(1+pl) + Lg^(1+pl))^(pl/(1+pl)) * Lb^(-pl));

% Brown wage from labor demand (equation 18)
wB_demand = (1-alfa) * yB * (pB - theta1*ab^theta2 - tau*(1-ab)*(1-ps)*yB^(-ps)) / Lb;

% Green wage from labor supply (equation 5)  
wG_supply = (1-omega)/omega * c / ((1-L) * (Lb^(1+pl) + Lg^(1+pl))^(pl/(1+pl)) * Lg^(-pl));

% Equilibrium conditions (residuals should be zero)
F = [
    % (1) Brown wage equilibrium: labor supply = labor demand
    wB_supply - wB_demand
    
    % (2) Green wage equilibrium: labor supply = labor demand  
    wG_supply - wG
    
    % (3) Green capital demand
    rkG * kG - alfa * pG * yG
];

end
