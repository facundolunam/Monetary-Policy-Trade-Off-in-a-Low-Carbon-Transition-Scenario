%% ========================================================================
%  EXPORT LATEX TABLES: STANDARD (phi_e=0) vs AUGMENTED (phi_e free)
%  =======================================================================
%  Inputs (DO NOT CHANGE NAMES):
%    - results_comprehensive.mat        (surprise shock eps_tau)
%    - results_comprehensive_news.mat   (anticipated shock eps_tau_news)
%
%  Output:
%    - Tables_Optimal_Taylor.tex
% ========================================================================
clear; clc; close all;

%% ----------------------------
%  Load (names fixed)
% ----------------------------
S = load('results_comprehensive.mat');
N = load('results_comprehensive_news.mat');

surprise = build_pack(S, 'Surprise');
news     = build_pack(N, 'News');

%% ----------------------------
%  Write LaTeX
% ----------------------------
outFile = 'Tables_Optimal_Taylor.tex';
fid = fopen(outFile, 'w');
if fid < 0, error('Could not open %s', outFile); end

% =========================================================
% TABLE 1
% =========================================================
fprintf(fid, '%%%% ============================================================================\n');
fprintf(fid, '%%%% TABLE 1: OPTIMAL TAYLOR RULE PARAMETERS (STANDARD vs AUGMENTED)\n');
fprintf(fid, '%%%% ============================================================================\n\n');

fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Optimal Taylor Rule Parameters and Outcomes: Standard ($\\phi_e=0$) vs Emissions-Augmented ($\\phi_e$ free)}\n');
fprintf(fid, '\\label{tab:optimal_params_std_aug}\n');
fprintf(fid, '\\begin{threeparttable}\n');
fprintf(fid, '\\small\n');
fprintf(fid, '\\begin{tabular}{llcccccc}\n'); 
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Method & Criterion & $\\phi_\\pi$ & $\\phi_y$ & $\\phi_e$ & CE (\\%%) & $L_{CB}$ & $e_{cum}$ \\\\\n');
fprintf(fid, '\\midrule\n');

% Panel A: OSR (optional)
if surprise.has_osr
    fprintf(fid, '\\multicolumn{8}{l}{\\textit{Panel A: OSR (Order=1, Unconditional Variance)}} \\\\\n');
    fprintf(fid, '\\addlinespace\n');
    fprintf(fid, 'OSR ($L_{CB}$) & Standard & %.2f & %.2f & --- & --- & Var=%.4f & --- \\\\\n', ...
        surprise.osr_std.phipi, surprise.osr_std.phiy, surprise.osr_std.loss);
    fprintf(fid, 'OSR ($L_{CB}$) & Augmented & %.2f & %.2f & %.3f & --- & Var=%.4f & --- \\\\\n', ...
        surprise.osr_aug.phipi, surprise.osr_aug.phiy, surprise.osr_aug.phie, surprise.osr_aug.loss);
    fprintf(fid, '\\addlinespace\n');
    fprintf(fid, '\\midrule\n');
    panelB = 'Panel B';
    panelC = 'Panel C';
else
    panelB = 'Panel A';
    panelC = 'Panel B';
end

% Panel B: Surprise
fprintf(fid, '\\multicolumn{8}{l}{\\textit{%s: GIRF (Order=2, Surprise Shock $\\varepsilon_\\tau$)}} \\\\\n', panelB);
fprintf(fid, '\\addlinespace\n');

% 1. Standard (Max Welfare)
fprintf(fid, 'GIRF & Std (Max Welf) & %.2f & %.2f & %.3f & %.3f & %.3e & %.3f \\\\\n', ...
    surprise.std_welfare.phipi, surprise.std_welfare.phiy, surprise.std_welfare.phie, ...
    surprise.std_welfare.CE, surprise.std_welfare.LCB, surprise.std_welfare.e);

% 2. Standard (Min CB Loss)
fprintf(fid, 'GIRF & Std (Min $L_{CB}$) & %.2f & %.2f & %.3f & %.3f & %.3e & %.3f \\\\\n', ...
    surprise.std_cb.phipi, surprise.std_cb.phiy, surprise.std_cb.phie, ...
    surprise.std_cb.CE, surprise.std_cb.LCB, surprise.std_cb.e);

% 3. Augmented (Max Welfare) - REMOVED BOLD
fprintf(fid, 'GIRF & Aug (Max Welf) & %.2f & %.2f & %.3f & %.3f & %.3e & %.3f \\\\\n', ...
    surprise.aug_welfare.phipi, surprise.aug_welfare.phiy, surprise.aug_welfare.phie, ...
    surprise.aug_welfare.CE, surprise.aug_welfare.LCB, surprise.aug_welfare.e);

% 4. Augmented (Min CB Loss) - REMOVED BOLD
fprintf(fid, 'GIRF & Aug (Min $L_{CB}$) & %.2f & %.2f & %.3f & %.3f & %.3e & %.3f \\\\\n', ...
    surprise.aug_cb.phipi, surprise.aug_cb.phiy, surprise.aug_cb.phie, ...
    surprise.aug_cb.CE, surprise.aug_cb.LCB, surprise.aug_cb.e);

fprintf(fid, '\\addlinespace\n');
fprintf(fid, '\\midrule\n');

% Panel C: News
fprintf(fid, '\\multicolumn{8}{l}{\\textit{%s: GIRF (Order=2, Anticipated Shock $\\varepsilon_\\tau^{news}$)}} \\\\\n', panelC);
fprintf(fid, '\\addlinespace\n');

% 1. Standard (Max Welfare)
fprintf(fid, 'GIRF & Std (Max Welf) & %.2f & %.2f & %.3f & %.3f & %.3e & %.3f \\\\\n', ...
    news.std_welfare.phipi, news.std_welfare.phiy, news.std_welfare.phie, ...
    news.std_welfare.CE, news.std_welfare.LCB, news.std_welfare.e);

% 2. Standard (Min CB Loss)
fprintf(fid, 'GIRF & Std (Min $L_{CB}$) & %.2f & %.2f & %.3f & %.3f & %.3e & %.3f \\\\\n', ...
    news.std_cb.phipi, news.std_cb.phiy, news.std_cb.phie, ...
    news.std_cb.CE, news.std_cb.LCB, news.std_cb.e);

% 3. Augmented (Max Welfare) - REMOVED BOLD
fprintf(fid, 'GIRF & Aug (Max Welf) & %.2f & %.2f & %.3f & %.3f & %.3e & %.3f \\\\\n', ...
    news.aug_welfare.phipi, news.aug_welfare.phiy, news.aug_welfare.phie, ...
    news.aug_welfare.CE, news.aug_welfare.LCB, news.aug_welfare.e);

% 4. Augmented (Min CB Loss) - REMOVED BOLD
fprintf(fid, 'GIRF & Aug (Min $L_{CB}$) & %.2f & %.2f & %.3f & %.3f & %.3e & %.3f \\\\\n', ...
    news.aug_cb.phipi, news.aug_cb.phiy, news.aug_cb.phie, ...
    news.aug_cb.CE, news.aug_cb.LCB, news.aug_cb.e);

fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\begin{tablenotes}\n');
fprintf(fid, '\\footnotesize\n');
fprintf(fid, '\\item \\textit{Notes:} Standard Taylor rules restrict $\\phi_e=0$. ');
fprintf(fid, 'Augmented rules allow $\\phi_e$ to vary. ');
fprintf(fid, 'Columns report: (1) Welfare as Consumption Equivalent (CE \\%%), ');
fprintf(fid, '(2) Cumulative Discounted CB Loss ($L_{CB}$), and ');
fprintf(fid, '(3) Cumulative Emissions ($e_{cum}$). ');
fprintf(fid, 'GIRF metrics computed under order=2 pruned simulation.\n');
fprintf(fid, '\\end{tablenotes}\n');
fprintf(fid, '\\end{threeparttable}\n');
fprintf(fid, '\\end{table}\n\n\n');

% =========================================================
% TABLE 2: GAINS
% =========================================================

fprintf(fid, '%%%% ============================================================================\n');
fprintf(fid, '%%%% TABLE 2: GAINS/LOSSES OF AUGMENTED RELATIVE TO STANDARD\n');
fprintf(fid, '%%%% ============================================================================\n\n');

fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Gains/Losses of Emissions-Augmented Rule Relative to Standard Rule Benchmarks ($\\phi_e=0$)}\n');
fprintf(fid, '\\label{tab:gains_std_vs_aug}\n');
fprintf(fid, '\\begin{threeparttable}\n');
fprintf(fid, '\\small\n');
fprintf(fid, '\\begin{tabular}{lccc|ccc}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, '& \\multicolumn{3}{c|}{Surprise Shock ($\\varepsilon_\\tau$)} & \\multicolumn{3}{c}{Anticipated Shock ($\\varepsilon_\\tau^{news}$)} \\\\\n');
fprintf(fid, '\\cmidrule(lr){2-4} \\cmidrule(lr){5-7}\n');
fprintf(fid, 'Comparison & $\\Delta$CE (pp) & $\\Delta L_{CB}$ (\\%%) & $\\Delta e$ (\\%%) & $\\Delta$CE (pp) & $\\Delta L_{CB}$ (\\%%) & $\\Delta e$ (\\%%) \\\\\n');
fprintf(fid, '\\midrule\n');

% Comparison 1: Aug(Max Welfare) vs Std(Max Welfare)
dCE_S_W  = (surprise.aug_welfare.CE - surprise.std_welfare.CE)*100; 
dLCB_S_W = (surprise.std_welfare.LCB - surprise.aug_welfare.LCB)/abs(surprise.std_welfare.LCB)*100;
de_S_W   = (abs(surprise.std_welfare.e) - abs(surprise.aug_welfare.e))/abs(surprise.std_welfare.e)*100;

dCE_N_W  = (news.aug_welfare.CE - news.std_welfare.CE)*100; 
dLCB_N_W = (news.std_welfare.LCB - news.aug_welfare.LCB)/abs(news.std_welfare.LCB)*100;
de_N_W   = (abs(news.std_welfare.e) - abs(news.aug_welfare.e))/abs(news.std_welfare.e)*100;

fprintf(fid, 'Aug (Max Welfare) vs Std (Max Welfare) & %.3f & %.2f & %.1f & %.3f & %.2f & %.1f \\\\\n', ...
    dCE_S_W, dLCB_S_W, de_S_W, dCE_N_W, dLCB_N_W, de_N_W);

% Comparison 2: Aug(Min LCB) vs Std(Min LCB)
dCE_S_C  = (surprise.aug_cb.CE - surprise.std_cb.CE)*100; 
dLCB_S_C = (surprise.std_cb.LCB - surprise.aug_cb.LCB)/abs(surprise.std_cb.LCB)*100;
de_S_C   = (abs(surprise.std_cb.e) - abs(surprise.aug_cb.e))/abs(surprise.std_cb.e)*100;

dCE_N_C  = (news.aug_cb.CE - news.std_cb.CE)*100; 
dLCB_N_C = (news.std_cb.LCB - news.aug_cb.LCB)/abs(news.std_cb.LCB)*100;
de_N_C   = (abs(news.std_cb.e) - abs(news.aug_cb.e))/abs(news.std_cb.e)*100;

fprintf(fid, 'Aug (Min $L_{CB}$) vs Std (Min $L_{CB}$) & %.3f & %.2f & %.1f & %.3f & %.2f & %.1f \\\\\n', ...
    dCE_S_C, dLCB_S_C, de_S_C, dCE_N_C, dLCB_N_C, de_N_C);

fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\begin{tablenotes}\n');
fprintf(fid, '\\footnotesize\n');
fprintf(fid, '\\item \\textit{Notes:} $\\Delta$CE is the difference in welfare (consumption-equivalent) in percentage points. ');
fprintf(fid, '$\\Delta L_{CB}$ is the percent reduction in discounted CB loss (positive values indicate improvement). ');
fprintf(fid, '$\\Delta e$ is the percent reduction in cumulative emissions (positive means larger reductions).\n');
fprintf(fid, '\\end{tablenotes}\n');
fprintf(fid, '\\end{threeparttable}\n');
fprintf(fid, '\\end{table}\n');

fclose(fid);
fprintf('Tables exported to %s\n', outFile);

%% ========================================================================
%  HELPER: Unpack structs
% ========================================================================
function p = build_pack(S, label)
    if isfield(S, 'osr_LCB_std')
        p.has_osr = true;
        p.osr_std = S.osr_LCB_std;
        p.osr_aug = S.osr_LCB_aug;
    else
        p.has_osr = false;
    end
    
    p.std_welfare = S.girf_standard_W;
    p.std_cb      = S.girf_standard_CB;
    p.aug_welfare = S.girf_welfare;
    p.aug_cb      = S.girf_LCB;
    
    fprintf('Loaded %s pack.\n', label);
end