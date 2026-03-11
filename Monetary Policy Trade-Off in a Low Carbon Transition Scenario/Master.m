addpath '/Applications/Dynare/6.1-arm64/matlab'
Compute_Moments

%Compute Optimal Taylor for each scenario:

Compute_Optimal_Taylor(2000, 0.01, 'eps_tau', 'results_comprehensive.mat')
Compute_Optimal_Taylor(2000, 0.01, 'eps_tau_news', 'results_comprehensive_news.mat')

Export_Tables

%Plot the IRFS
Compute_GIRF_Surprise
Plot_Surprise

%Plot the IRFS
Compute_GIRF_Gradual
Plot_Gradual


Robustness_surprise
Robustness_Gradual