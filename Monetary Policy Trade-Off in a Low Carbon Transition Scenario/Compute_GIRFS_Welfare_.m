%% ========================================================================
%  PLOT COMPARISON: TWO POLICY RULES (IRF OVERLAY) - COLORBLIND FRIENDLY
%  ========================================================================
clear; clc; close all;

% -------------------------------------------------------------------------
% 1. CONFIGURE COMPARISON
% -------------------------------------------------------------------------

% --- COLORBLIND FRIENDLY PALETTE (IBM Design Language) ---
% Hero Color (Welfare/Optimal): IBM Blue
color_hero = [0.39, 0.56, 1.00]; 
% Baseline Color (Standard): Dark Grey/Black (High Contrast)
color_comp = [0.10, 0.10, 0.10]; 

% --- OPTION A: Welfare vs. Standard ---
file_main = 'GIRF_Welfare_Optimal.mat';  
file_comp = 'GIRF_Standard_Rule.mat';    
label_main = 'Welfare Optimal (\phi_e > 0)';
label_comp = 'Standard Welfare Optimal (\phi_e = 0)'; % Updated label for clarity
plot_title = 'Welfare-Augmented vs. Standard Rule (Surprise Shock)';

% Variables to plot
vars_plot = {'y', 'c', 'i', 'pi', 'r', 'e', 'yB', 'pB', 'yG'}; 

% --- VARIABLE NAME MAPPING (For Pretty Titles) ---
% Map code names to readable LaTeX titles
titleMap = containers.Map();
titleMap('y')  = 'Output';
titleMap('c')  = 'Consumption';
titleMap('i')  = 'Investment';
titleMap('pi') = 'Inflation';
titleMap('r')  = 'Interest Rate';
titleMap('e')  = 'Emissions';
titleMap('yB') = 'Brown Output';
titleMap('pB') = 'Price of Brown Goods';
titleMap('yG') = 'Green Output';

% -------------------------------------------------------------------------
% 2. LOAD DATA
% -------------------------------------------------------------------------
d1 = load(file_main); data1 = d1.out;
d2 = load(file_comp); data2 = d2.out;

% Check time horizon match
if length(data1.t) ~= length(data2.t)
    warning('Time horizons differ! Truncating to shorter length.');
    T_len = min(length(data1.t), length(data2.t));
else
    T_len = length(data1.t);
end
t_axis = 0:(T_len-1);

% -------------------------------------------------------------------------
% 3. PLOTTING LOOP
% -------------------------------------------------------------------------
nvars = numel(vars_plot);
nrows = 3; 
ncols = 3;

% Create figure with decent size
figure('Name', plot_title, 'Color','w', 'Position', [100 100 1200 800]);

for j = 1:nvars
    var_name = vars_plot{j};
    
    % Find column indices
    idx1 = find(strcmp(data1.vars, var_name), 1);
    idx2 = find(strcmp(data2.vars, var_name), 1);
    
    if isempty(idx1) || isempty(idx2)
        warning('Variable %s not found. Skipping.', var_name);
        continue;
    end
    
    % Extract Mean Paths
    y1 = data1.mean(1:T_len, idx1);
    y2 = data2.mean(1:T_len, idx2);
    
    subplot(nrows, ncols, j); hold on;
    
    % --- PLOT LINES ---
    
    % 1. Comparison Rule (Black/Grey Dashed)
    % We plot this first so the Hero line sits on top
    h2 = plot(t_axis, y2, '--', ...
        'Color', color_comp, ...
        'LineWidth', 2); 
    
    % 2. Main Rule (IBM Blue Solid)
    h1 = plot(t_axis, y1, '-', ...
        'Color', color_hero, ...
        'LineWidth', 2.5);
    
    % --- STYLING ---
    grid on;
    xlim([0, T_len-1]);
    
    % Set Title using the Map (with fallback)
    if isKey(titleMap, var_name)
        nice_title = titleMap(var_name);
    else
        nice_title = var_name; % Fallback
    end
    title(nice_title, 'Interpreter', 'latex', 'FontSize', 12, 'FontWeight', 'bold');
    
    % Y-Label logic
    if ismember(var_name, {'pi', 'r'})
        ylabel('Annualized %', 'FontSize', 10);
    else
        ylabel('% Deviation', 'FontSize', 10);
    end
    
    % Zero line for reference (Thin Grey)
    yline(0, 'Color', [0.6 0.6 0.6], 'LineWidth', 1.0);
    
    hold off;
end

% -------------------------------------------------------------------------
% 4. SHARED LEGEND
% -------------------------------------------------------------------------
% Place legend in the first subplot or a specific empty slot
% We use 'Interpreter', 'latex' to make the legend pretty too
subplot(nrows, ncols, 1);
legend([h1, h2], {label_main, label_comp}, ...
    'Location', 'best', ...
    'FontSize', 9, ...
    'Box', 'on', ...
    'Interpreter', 'tex'); % Use tex here to handle \phi usually better in legends than latex

% Add Main Title
sgtitle(plot_title, 'FontSize', 16, 'FontWeight', 'bold');