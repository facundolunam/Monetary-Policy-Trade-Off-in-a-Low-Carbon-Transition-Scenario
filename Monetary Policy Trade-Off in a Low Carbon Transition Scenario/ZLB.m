%% ========================================================================
%  ZLB SANITY CHECK: Does the "Green Cushion" break the Zero Lower Bound?
%  ========================================================================
%  This script loads the IRF results, reconstructs the LEVEL of the 
%  nominal interest rate, and checks if it violates the ZLB constraint.
% ========================================================================
clear; clc; close all;

% 1. Load the Welfare-Optimal Result
% (Make sure this matches your file name)
filename = 'GIRF_Standard_Welfare.mat'; 

if ~exist(filename, 'file')
    error('File %s not found. Run the GIRF generator first.', filename);
end
d = load(filename);
out = d.out;

% 2. Extract Data
var_name = 'r';
idx = find(strcmp(out.vars, var_name), 1);

if isempty(idx)
    error('Variable "r" (Nominal Rate) not found in the results.');
end

% Get the annualized deviation path (Mean IRF)
r_dev_annualized = out.mean(:, idx); % This is 400 * log(Rt / Rss)

% Get the Steady State (Gross Quarterly Rate)
if isfield(out.ss, 'r')
    R_ss = out.ss.r;
else
    % Fallback if SS wasn't saved correctly, assuming 4% annual
    warning('SS not found, assuming R_ss = 1.01 (4% annual)');
    R_ss = 1.0101; 
end

% 3. Reconstruct the LEVEL of the Nominal Rate
% Formula: Rt = Rss * exp( deviation / 400 )
R_level_gross = R_ss .* exp(r_dev_annualized / 400);

% Convert to Net Annualized Percentage (The number Central Banks quote)
% e.g., 1.05 -> 5.0%
R_level_net_ann = 400 * (R_level_gross - 1);

% 4. Visualization
figure('Name', 'ZLB Check', 'Color', 'w');

% Plot the implied path of the Interest Rate
plot(out.t, R_level_net_ann, 'LineWidth', 2.5, 'Color', [0.85, 0.33, 0.10]); hold on;

% Plot the Zero Lower Bound
yline(0, 'k--', 'Zero Lower Bound', 'LineWidth', 2);

% Plot Steady State
yline(400*(R_ss-1), 'Color', [0.5 0.5 0.5], 'LineStyle', ':', 'LineWidth', 1.5);

title(['Nominal Interest Rate Path: ' out.spec_name], 'FontSize', 14);
ylabel('Annualized Net Rate (%)', 'FontSize', 12);
xlabel('Quarters', 'FontSize', 12);
grid on;
ylim([min(-1, min(R_level_net_ann)-0.5), max(5, max(R_level_net_ann)+0.5)]);

% 5. Analysis Report
min_rate = min(R_level_net_ann);
violates_ZLB = min_rate < 0;

fprintf('\n========================================\n');
fprintf('  ZLB COMPLIANCE REPORT\n');
fprintf('========================================\n');
fprintf('Scenario: %s\n', out.spec_name);
fprintf('Steady State Rate: %.2f%%\n', 400*(R_ss-1));
fprintf('Minimum Rate Hit:  %.2f%%\n', min_rate);
fprintf('----------------------------------------\n');

if violates_ZLB
    fprintf('result: [VIOLATION] The optimal rule hits the ZLB.\n');
    fprintf('Implied negative rate gap: %.2f pp\n', abs(min_rate));
    fprintf('Recommendation: Admit this in the paper. Discuss "Shadow Rates" or QE.\n');
else
    fprintf('Result: [SAFE] The optimal rule respects the ZLB.\n');
    fprintf('Buffer remaining: %.2f pp\n', min_rate);
    fprintf('Recommendation: Highlight this feasibility in the conclusion.\n');
end
fprintf('========================================\n\n');