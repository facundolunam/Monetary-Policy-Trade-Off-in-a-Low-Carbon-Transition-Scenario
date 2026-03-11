 %% Facundo Luna (2025)
% Navigating the Transition to a Low Carbon Economy
% Parameters of the model

%% Parameters
epsilon=6;               % Elasticity of substitution between differentiated goods (NAWM)
sig = 10;                        % risk aversion (NAWM)
ies = 1.50000000;                      % Intertemporal Elasticity of Substitution
delta=0.025;                  % depreciation rate (NAWM)
chi=0.965;                     % survivial rate of bankers (NAWM)
csi=2;                        % elasticity of substitution btw green and brown capital (CHM 21) 
ps=0.4;                       % elasticity of emissions with respect to output (CHM 21)
deltax=0.0035;                % pollution depreciation (GH 21)
D0=-0.0076;                   % constant in damage function (GH 21)
D1tilde=8.10e-6;              % 1st order coefficient term in damage function, before adjustment  (GH 21)
D2tilde=1.05e-8;              % 2nd order coefficient term in damage function, before adjustment  (GH 21)
alfa=0.33;                    % elasticity of production wrt capital (NAWM)
pi=1.005;                     % steady state inflation (ECB target)
omega=0.32;                   % Labor Disutility
pl=1;
kappaFG=3;
theta1 = 0.0334;
theta2 = 2.6;

% Targets
rr=1.005;                     % real interest rate: 2% in the annualized steady state (NAWM)
RoW=8;                    % rr Row RoW emissions/EA emissions (our_world_in_data) 
KG=0.2;                       % green capital out of total capital (Giovanardi et. al)
lev=6;                        % steady-state leverage (NAWM)
sp=0.02/4;                  % steady state corporate spread (NAWM)
G=0.215;                      % public spending/GDP ratio (GK11)
XGtC=851;                     % DICE 2016R2

% Steady State for bank values
betta=1/rr;                                 % discount factor
iota=(1-chi*(sp*lev+1/betta))/lev;          % transfer for new bankers
nu=(1-chi)/(1-chi*betta*(sp*lev+1/betta));  % bank discount factor
theta=nu/lev+betta*nu*sp;                   % absconding share

% Parameters that do not affect the ss
kappaI=5.5;             % investment adjustment cost (NAWM)
phipi=1.5;               % mp response to inflation (NAWM) 
phiy=0.25;                   % mp response to output (NAWM) 
rhor=0.8;                % monetary policy inertia (NAWM)
rhoa=0.95;                % tfp persistence (NAWM)
rhoc=0.7;                % climate shock persistence
rho_xi=0.66;
calvo=0.75;               % price rigidity in calvo framework (NAWM)
kappaP=(epsilon-1)*calvo/(pi^2*(1-calvo)*(1-betta*calvo)); % 


spG=sp;                                         % green spread            
spB=sp;                                         % brown spread
rG=rr+spG;                                      % loan rate for green bonds
rB=rr+spB;                                      % loan rate for brown bonds
rkG=rG-(1-delta);                               % rental rate of green capital
rkB=rB-(1-delta);                               % rental rate of brown capital
pI=(epsilon-1)/epsilon;                         % real marginal costs
r=pi/betta;                                     % nominal interest rate
D=D0+D1tilde*XGtC+D2tilde*XGtC^2;               % damage function
A=1-D;  
tau_ss = 0.01;
phie=0.0;
rho_tau = 0.99;
rho_mp = 0.8; 
% - (alpha0*X)^(1-1/ies)