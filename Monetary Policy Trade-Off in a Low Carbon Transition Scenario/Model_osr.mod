%% Facundo Luna
%% Baseline Models with different Taylor Rules - Stochastic Version
% This version: January 2026 - With Optimal Abatement (ab > 0)


close all;

%%%%%%%%%%%%%%%%%%%%%%%Endogenous Variables %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
var

V       % Value Function
CE      % Certainty Equivalence
c       % consumption
rkG     % rental rate of green capital
rkB     % rental rate of brown capital
wB      % Brown real wage
wG      % Green real wage
L       % hours worked
Lb      % brown hours
Lg      % green hours
y       % output
k       % capital
kB      % brown capital
kG      % green capital
qG      % Tobin Q
qB      % Tobin Q
i       % investment
iG      % Green Investment
iB      % Brown Investment
r       % nominal rate
pI      % real marginal cost
pi      % inflation
yB      % brown output
yG      % green output
pG      % green price
pB      % brown price
n       % net worth
nu      % stochastic discount factor of banks
lev     % leverage
levG    % green leverage
spB     % brown spread
spG     % green spread
spGB    % green-brown spread
rB      % brown return
rG      % green return
b       % total bonds
bG      % green bonds
bB      % brown bonds
A       % TFP
X       % pollution
e       % emissions
a       % exogenous TFP
r_temp  % Aux var for the ZLB
rGE     % expected green return
rBE     % expected brown return
levB    % brown leverage
ab      % Abatement 
Z       % Abatement Cost
M       % SDF
sg      % Share of Green Bonds
skG     % Share of Green Capital
y_gap   % Output Gap
dr      % Interest Rate Volatility
L_CB    % Central Bank Loss Function
D       % Deposits
tau_end % Endogenous carbon tax
mp
pidev
;
%%

%%%%%%%%%%%%%%%%%%%%%%%Exogenous Variables%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
varexo 
va          % productivity shock
eps_tau     % Carbon tax shock
eps_tau_news % Anticipated carbon tax shock
eps_mp  % monetary policy innovation

;  
    
%%
%%%%%%%%%%%%%%%%%%%%%%%Parameters%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

parameters

betta 
alfa 
epsilon
delta
ies
chi
csi
iota
theta
piss
ps
deltax
D0 
D1 
D2  
erow
pl
levss
nuss
spss
Ass
yss
yBss
pBss
zeta 
gss 
levGss
kGss
kss
kappaI
phipi
phiy
rhor
rhoc
rhoa
kappaP
rss    
levBss
bstar
omega
sig
alpha0
kappaFG
psi
ess
theta1 
theta2

rho_tau
tau_ss
abss    % Steady state abatement (NEW)
Zss     % Steady state abatement cost (NEW)
phie
rho_mp 
;

load par_ce;
phipi = 2.0;
phiy = 0.08;
phie = 0.0;  % load mat file created by ComputeSS_with_abatement.m
for jj=1:length(M_.param_names)
    set_param_value(M_.param_names{jj}, eval(M_.param_names{jj})); 
end



%%
%%%%%%%%%%%%%%%%%%%%%%%Non-Linear Model%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

model;

 

%_____________________________
% Households 1-6
%_____________________________
V = ((1-betta)*(((c - rhoc*c(-1))^omega*(1-L)^(1-omega))^(1-1/ies)) 
    + betta*(CE^((1-1/ies)/(1-sig))))^(1/(1-1/ies));                      %(1)


CE = V(+1)^(1-sig);                                                       %(2)

1 = M*r/pi(+1);                                                           %(3)

(1-L)*(Lb^(1+pl)+Lg^(1+pl))^(pl/(1+pl))*Lb^(-pl) = (1-omega)/omega*c/wB;  %(4)

(1-L)*(Lb^(1+pl)+Lg^(1+pl))^(pl/(1+pl))*Lg^(-pl) = (1-omega)/omega*c/wG;  %(5)

%M = betta*(c - rhoc*c(-1))/(c(+1)- rhoc*c) 
%    * (((c(+1)- rhoc*c)^omega*(1-L(+1))^(1-omega))^(1-1/ies)) 
%    / (((c - rhoc*c(-1))^omega*(1-L)^(1-omega))^(1-1/ies))
%    * ((V(+1)^(1-sig))/CE)^((1/ies-sig)/(1-sig));                         %(6)


M = betta*(c - rhoc*c(-1))/(c(+1)- rhoc*c) * (((c(+1)- rhoc*c)^omega*(1-L(+1))^(1-omega))^(1-1/ies)) 
    / (((c - rhoc*c(-1))^omega*(1-L)^(1-omega))^(1-1/ies))* ((V(+1)^(1-sig))/CE)^((1/ies-sig)/(1-sig));                        %(6)

%_____________________________
% Capital Producers 7-10
%_____________________________
kB = (1-delta)*kB(-1) + (1-kappaI/2*(iB/iB(-1)-1)^2)*iB;              %(7)

kG = (1-delta)*kG(-1) + (1-kappaI/2*(iG/iG(-1)-1)^2)*iG;              %(8)

1 = qB*(1 - kappaI/2*(iB/iB(-1)-1)^2 - kappaI*(iB/iB(-1)-1)*iB/iB(-1))
    + kappaI*M*qB(+1)*(iB(+1)/iB-1)*(iB(+1)/iB)^2;                        %(9)

1 = qG*(1 - kappaI/2*(iG/iG(-1)-1)^2 - kappaI*(iG/iG(-1)-1)*iG/iG(-1))
    + kappaI*M*qG(+1)*(iG(+1)/iG-1)*(iG(+1)/iG)^2;                        %(10)

%_____________________________   
% Intermediate Goods Firms 11-14
%_____________________________
yG = (1-zeta)*(pG/pI)^(-csi)*y;                                           %(11)

yB = zeta*(pB/pI)^(-csi)*y;                                               %(12)

y^((csi-1)/csi) = (1-zeta)^(1/csi)*(yG)^((csi-1)/csi) 
                + (zeta)^(1/csi)*(yB)^((csi-1)/csi);                       %(13)

(pi-piss)*pi = M*y(+1)/y*pi(+1)*(pi(+1)-piss) 
             + epsilon/kappaP*(pI-(epsilon-1)/epsilon);                   %(14)

%_____________________________
% Final Goods Producers 15-24
%_____________________________
yG = A*(kG(-1))^(alfa)*Lg^(1-alfa);                                   %(15)

yB = A*(kB(-1))^(alfa)*Lb^(1-alfa);                                   %(16)

(1-alfa)*pG*yG = wG*Lg;                                                   %(17)

% Brown labor demand with abatement
(1-alfa)*yB*(pB - theta1*ab^theta2 - tau_end*(1-ab)*(1-ps)*yB^(-ps)) = wB*Lb;  %(18)

alfa*pG*yG = rkG*kG(-1);                                                  %(19)

% Brown capital demand with abatement
alfa*yB*(pB - theta1*ab^theta2 - tau_end*(1-ab)*(1-ps)*yB^(-ps)) = rkB*kB(-1);  %(20)

rkG = rG*qG(-1) - (1-delta)*qG;                                       %(21)

rkB = rB*qB(-1) - (1-delta)*qB;                                       %(22)

% Abatement FOC: tau_end * yB^(-ps) = theta1 * theta2 * ab^(theta2-1)
% Rearranged to solve for ab (with small eps for numerical stability)
% Write as FOC form:
ab = (tau_end * yB^(-ps) / (theta1 * theta2))^(1/(theta2-1));

Z = (theta1*ab^theta2) * yB;
%_____________________________
% Banks 25-35
%_____________________________
lev = M*nu(+1)*(r/pi(+1) + (rG(+1)-rB(+1))*levG - kappaFG/2*(levG/lev-bstar)^2)
    / (theta - M*nu(+1)*(rB(+1)-r/pi(+1)));                               %(25)

lev = b/n;                                                               %(26)

n = chi*((rB-r(-1)/pi)*lev(-1) + (rG-rB)*levG(-1) + r(-1)/pi 
    - kappaFG/2*(levG(-1)/lev(-1)-bstar)^2)*n(-1) + iota*b;              %(28)

nu = 1 - chi + chi*M*nu(+1)*((rG(+1)-rB(+1))*levG + (rB(+1)-r/pi(+1))*lev 
    - kappaFG/2*(levG/lev-bstar)^2 + r/pi(+1));                           %(29)

M*nu(+1)*(rG(+1)-rB(+1) - kappaFG/lev*(levG/lev-bstar)) = 0;              %(30)

spG = rG(+1) - r/pi(+1);                                                  %(31)

spB = rB(+1) - r/pi(+1);                                                  %(32)

spGB = rG(+1) - rB(+1);                                                   %(33)

levG = bG/n;                                                             %(34)

D = bG + bB - n;                                                        %(35)

%_____________________________
% Market Clearing 36-47           
%_____________________________
L = (Lg^(1+pl) + Lb^(1+pl))^(1/(1+pl));                                   %(36)

k = kG + kB;                                                              %(37)

i = iB + iG;                                                              %(38)

% Resource constraint includes abatement cost Z
y = c + i + gss + (kappaP/2*(pi-piss)^2)*y 
    + kappaFG*n(-1)/2*(levG(-1)/lev(-1)-bstar)^2 + Z ;         %(39)

bG = qG*kG;                                                               %(40)

bB = qB*kB;                                                               %(41)

b = bG + bB;                                                              %(44)

%_____________________________
% Pollution 48-50
%_____________________________
A = (1 - D0 - D1*X - D2*X^2)*a;                                           %(48)

X = (1-deltax)*X(-1) + e + erow;                                          %(49)

% Emissions reduced by abatement
e = (1-ab)*yB^(1-ps);                                                     %(50)

%_____________________________
% Policy 51-54
%_____________________________
#psi4 = 0.10;
#psi5 = 0.20;
#psi6 = 0.30;
#psi7 = 0.25;
#psi8 = 0.15;
%tau_end = (1-rho_tau)*tau_ss + rho_tau*tau_end(-1) + eps_tau + eps_tau_news(-8); %(53)
% Anticipated component is phased in over 4–8 quarters after the announcement
tau_end = (1-rho_tau)*tau_ss + rho_tau*tau_end(-1)
        + eps_tau
        + psi4*eps_tau_news(-4)
        + psi5*eps_tau_news(-5)
        + psi6*eps_tau_news(-6)
        + psi7*eps_tau_news(-7)
        + psi8*eps_tau_news(-8);

%r_temp/rss = ((pi/piss)^phipi * (y/yss)^phiy * (e(-1)/e(-5))^phie)^(1-rhor) * (r(-1)/rss)^rhor * exp(mp);
r_temp/rss = ((pi/piss)^phipi * (y/yss)^phiy * ((e(-1)+e(-2)+e(-3)+e(-4))/(e(-5)+e(-6)+e(-7)+e(-8)))^phie)^(1-rhor) * (r(-1)/rss)^rhor * exp(eps_mp);
r = r_temp;                                                               %(54)

%_____________________________
% Exogenous Processes 55-57
%_____________________________
log(a) = rhoa*log(a(-1)) + va;                                            %(55)

mp = rho_mp*mp(-1) + eps_mp;
%_____________________________          
% Auxiliary Variables
%_____________________________
levB = bB/n;

rGE = rG(+1);

rBE = rB(+1);

sg = bG/b;

skG = kG/k;

y_gap = y - yss;

dr = r - r(-1);
pidev=log(pi/piss);
L_CB = pidev^2 + 1.042*y_gap^2 + 0.077*dr^2;

end;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%Steady State%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
steady_state_model;

% Exogenous
a = 1; 
tau_end = tau_ss;

% Household
M = betta;

% Financial
lev = levss;
nu = nuss;
spG = spss;
spB = spss;

% Interest rates
r = piss/betta;
r_temp = r;
rG = 1/betta + spG;                   
rB = 1/betta + spB;                
rkG = rG - (1-delta);             
rkB = rB - (1-delta);             

% Prices
pI = (epsilon-1)/epsilon;   
qB = 1;
qG = 1;
pi = piss;

% From calibration
y = yss;
pB = pBss;
k = kss;
kG = kGss;
kB = k - kG;
yB = yBss;  

% Optimal abatement from FOC: tau * yB^(-ps) = theta1 * theta2 * ab^(theta2-1)
ab = (tau_end * yB^(-ps) / (theta1 * theta2))^(1/(theta2-1));
% Abatement cost
Z = theta1 * ab^theta2 * yB;

% Emissions (reduced by abatement)
e = (1 - ab) * yB^(1-ps);
X = (e + erow) / deltax;
A = (1 - D0 - D1*X - D2*X^2) * a;

% Sector outputs and labor
pG = (1/(1-zeta) * (pI^(1-csi) - zeta*(pB^(1-csi))))^(1/(1-csi));
yG = (1-zeta) * (pG/pI)^(-csi) * y;   

Lb = (yB / (A * kB^alfa))^(1/(1-alfa));
Lg = (yG / (A * kG^alfa))^(1/(1-alfa));
L = (Lb^(1+pl) + Lg^(1+pl))^(1/(1+pl));

% Investment
iB = delta * kB;
iG = delta * kG;
i = iB + iG;                           

% Wages
wG = (1-alfa) * pG * yG / Lg;
% wB from brown labor demand with abatement:
wB = (1-alfa) * yB * (pB - theta1*ab^theta2 - tau_end*(1-ab)*(1-ps)*yB^(-ps)) / Lb;

g = gss;

% Consumption (resource constraint)
c = y - i - g - Z ; 

V = (((c-rhoc*c)^omega*(1-L)^(1-omega))^(1-1/ies))^(1/(1-1/ies));

%V = (((c-rhoc*c)^omega*(1-L)^(1-omega))^(1-1/ies))^(1/(1-1/ies));
CE = V^(1-sig); 

% Bonds
b = kB + kG;                     
bG = kG;                       
bB = kB;                                 
             
n = b / lev;                    
levG = (kG) / (b/lev);
levB = lev - levG;
D = bG + bB - n;  

rBE = rB;
rGE = rG;
spGB = 0;

sg = bG / b;
skG = kG / k;
y_gap = 0;
dr = 0;
L_CB = 0;
mp = 0;
pidev=0;
end;

steady;
model_diagnostics;


%% ========================================================================
%  STOCHASTIC SIMULATION
%  ========================================================================

shocks;
    var eps_tau      = (0.01)^2;
    var eps_tau_news = (0.01)^2;
    var va           = (0.01)^2;
    var eps_mp       = (0.0025)^2;
end;






osr_params phipi, phiy, phie;

osr_params_bounds;
    phipi, 1.1, 3.0;
    phiy, 0.0, 0.5;
    phie, -0.2, 0.3;
end;

optim_weights;
    pidev 1.0;
    y_gap 1.042;
    dr 0.077;
end;

stoch_simul(order=1, irf=0, periods=0, nograph);
osr(opt_algo=9, nograph) pidev y_gap dr;
