%% ========================================================================
%  PLOT COMPARISON: 4 RULES (IRF OVERLAY) - COLORBLIND FRIENDLY
%  ========================================================================
clear; clc; close all;

% -------------------------------------------------------------------------
% 1. CONFIGURE INPUTS
% -------------------------------------------------------------------------
% File names must match exactly what was generated in the previous script
files = {
    'GIRF_Standard_Welfare.mat';
    'GIRF_Standard_CBLoss.mat';
    'GIRF_Augmented_Welfare.mat';
    'GIRF_Augmented_CBLoss.mat'
};

% Legend Labels
labels = {
    'Std (Max Welfare)';
    'Std (Min L_{CB})';
    'Aug (Max Welfare)';
    'Aug (Min L_{CB})'
};

plot_title = 'Impulse Responses: Standard vs. Augmented Rules (Surprise Shock)';

% Variables to plot
vars_plot = {'y', 'c', 'i', 'pi', 'r', 'e', 'yB', 'pB', 'yG'}; 

% --- COLORBLIND FRIENDLY PALETTE (Okabe-Ito) ---
% 1. Black (Base)
% 2. Sky Blue [0.35, 0.70, 0.90]
% 3. Vermilion (Red-Orange) [0.85, 0.33, 0.10]
% 4. Bluish Green [0.00, 0.62, 0.45]

colors = [
    0.00, 0.00, 0.00; % Black (Std Welfare)
    0.35, 0.70, 0.90; % Sky Blue (Std Loss)
    0.85, 0.33, 0.10; % Vermilion (Aug Welfare - HERO)
    0.00, 0.62, 0.45  % Bluish Green (Aug Loss)
];

% Line Styles: Welfare = Solid, Loss = Dashed
styles = {'-', '.', '--', '-.'};

% Line Widths: Make the "Hero" (Aug Welfare) slightly thicker
widths = [1.5, 1.5, 2.5, 1.5];

% --- VARIABLE NAME MAPPING (LaTeX Titles) ---
titleMap = containers.Map();
titleMap('y')  = 'Output';
titleMap('c')  = 'Consumption';
titleMap('i')  = 'Investment';
titleMap('pi') = 'Inflation';
titleMap('r')  = 'Nominal Rate';
titleMap('e')  = 'Emissions';
titleMap('yB') = 'Brown Output';
titleMap('pB') = 'Price Brown Goods';
titleMap('yG') = 'Green Output';

% -------------------------------------------------------------------------
% 2. LOAD DATA
% -------------------------------------------------------------------------
data = cell(4,1);
min_T = inf;

for k = 1:4
    if exist(files{k}, 'file')
        d = load(files{k});
        data{k} = d.out;
        min_T = min(min_T, length(d.out.t));
    else
        error('File not found: %s. Run the generator script first.', files{k});
    end
end

t_axis = 0:(min_T-1);

% -------------------------------------------------------------------------
% 3. PLOTTING LOOP
% -------------------------------------------------------------------------
nvars = numel(vars_plot);
nrows = 3; 
ncols = 3;

% Create figure
figure('Name', plot_title, 'Color','w', 'Position', [100 100 1200 800]);

% Helper to store handles for legend
h_leg = [];

for j = 1:nvars
    var_name = vars_plot{j};
    
    subplot(nrows, ncols, j); hold on;
    
    % Loop through the 4 scenarios
    for k = 1:4
        D = data{k};
        
        % Find variable index
        idx = find(strcmp(D.vars, var_name), 1);
        
        if ~isempty(idx)
            y_path = D.mean(1:min_T, idx);
            
            % Plot Line
            hp = plot(t_axis, y_path, styles{k}, ...
                'Color', colors(k,:), ...
                'LineWidth', widths(k));
            
            % Save handle only from the first subplot for the legend
            if j == 1
                h_leg = [h_leg; hp];
            end
        end
    end
    
    % --- STYLING ---
    grid on; box on;
    xlim([0, min_T-1]);
    
    % Nice Title
    if isKey(titleMap, var_name)
        nice_title = titleMap(var_name);
    else
        nice_title = var_name;
    end
    title(nice_title, 'Interpreter', 'latex', 'FontSize', 12, 'FontWeight', 'bold');
    
    % Zero line
    yline(0, 'Color', [0.6 0.6 0.6], 'LineWidth', 0.5, 'HandleVisibility', 'off');
    
    % Labels
    if ismember(var_name, {'pi', 'r'})
        ylabel('Ann. %', 'FontSize', 9);
    else
        ylabel('% Dev', 'FontSize', 9);
    end
    
    hold off;
end

% -------------------------------------------------------------------------
% 4. SHARED LEGEND
% -------------------------------------------------------------------------
% Add a shared legend at the bottom or top
lgd = legend(h_leg, labels, ...
    'Orientation', 'horizontal', ...
    'Position', [0.5 0.02 0.05 0.05], ... % Manually centering at bottom
    'Interpreter', 'tex', ...
    'FontSize', 10, ...
    'Box', 'on');
set(lgd, 'Units', 'normalized');
% Center the legend properly
p = get(lgd, 'Position');
set(lgd, 'Position', [0.5 - p(3)/2, 0.01, p(3), p(4)]);

% Add Main Title
sgtitle(plot_title, 'FontSize', 14, 'FontWeight', 'bold');
exportgraphics(gcf, 'GIRF_Surprise.png', 'Resolution', 600);   

fprintf('Plot generated successfully.\n');

%% ========================================================================
%  PLOT FINANCIAL TRANSMISSION CHANNEL
%  ========================================================================
plot_title = 'Financial Transmission: Asset Stranding & Credit Spreads';
output_filename = 'GIRF_Financial_Channel.png';

% 1. Variables to plot (Financial Focus)
% -------------------------------------------------------------------------
% Row 1: Asset Prices & Bank Health (qB, qG, n)
% Row 2: Financial Frictions (lev, spB, spG)
vars_plot = {'qB', 'qG', 'n', 'lev', 'spB', 'spG'}; 

% 2. Styling (Okabe-Ito Palette)
% -------------------------------------------------------------------------
colors = [
    0.00, 0.00, 0.00; % Black (Std Welfare)
    0.35, 0.70, 0.90; % Sky Blue (Std Loss)
    0.85, 0.33, 0.10; % Vermilion (Aug Welfare - HERO)
    0.00, 0.62, 0.45  % Bluish Green (Aug Loss)
];
styles = {'-', '.', '--', '-.'};
widths = [1.5, 1.5, 2.5, 1.5]; % "Hero" line thicker

% 3. Variable Labels (LaTeX)
% -------------------------------------------------------------------------
titleMap = containers.Map();
titleMap('qB')  = 'Price of Brown Capital (Tobin Q)';
titleMap('qG')  = 'Price of Green Capital (Tobin Q)';
titleMap('n')   = 'Bank Net Worth';
titleMap('lev') = 'Bank Leverage';
titleMap('spB') = 'Brown Credit Spread';
titleMap('spG') = 'Green Credit Spread';

data = cell(4,1);
min_T = inf;
for k = 1:4
    if exist(files{k}, 'file')
        d = load(files{k});
        data{k} = d.out;
        min_T = min(min_T, length(d.out.t));
    else
        error('File not found: %s. Run the generator script first.', files{k});
    end
end
t_axis = 0:(min_T-1);

% 5. Plotting Loop (2x3 Grid)
% -------------------------------------------------------------------------
nvars = numel(vars_plot);
nrows = 2; 
ncols = 3;

figure('Name', plot_title, 'Color','w', 'Position', [100 100 1200 600]); % Wider, shorter figure

h_leg = [];
for j = 1:nvars
    var_name = vars_plot{j};
    subplot(nrows, ncols, j); hold on;
    
    for k = 1:4
        D = data{k};
        idx = find(strcmp(D.vars, var_name), 1);
        
        if ~isempty(idx)
            y_path = D.mean(1:min_T, idx);
            
            % Handle Annualized Spreads if necessary (usually spreads are annual)
            % If your model output is quarterly e.g. 0.0025, multiply by 400 for basis points
            % or 4 for percent. Assuming model output is already % deviation for now.
            
            hp = plot(t_axis, y_path, styles{k}, ...
                'Color', colors(k,:), ...
                'LineWidth', widths(k));
            
            if j == 1, h_leg = [h_leg; hp]; end
        end
    end
    
    grid on; box on;
    xlim([0, min_T-1]);
    
    % Title & Labels
    if isKey(titleMap, var_name)
        title(titleMap(var_name), 'Interpreter', 'latex', 'FontSize', 11, 'FontWeight', 'bold');
    else
        title(var_name, 'Interpreter', 'none');
    end
    
    yline(0, 'Color', [0.6 0.6 0.6], 'LineWidth', 0.5, 'HandleVisibility', 'off');
    
    if contains(var_name, 'sp')
        ylabel('Ann. %', 'FontSize', 9); % Spreads are usually annualized
    else
        ylabel('% Dev', 'FontSize', 9);
    end
    
    hold off;
end

% 6. Shared Legend & Save
% -------------------------------------------------------------------------
lgd = legend(h_leg, labels, ...
    'Orientation', 'horizontal', ...
    'Position', [0.5 0.02 0.05 0.05], ...
    'Interpreter', 'tex', ...
    'FontSize', 10, ...
    'Box', 'on');
set(lgd, 'Units', 'normalized');
p = get(lgd, 'Position');
set(lgd, 'Position', [0.5 - p(3)/2, 0.02, p(3), p(4)]);

sgtitle(plot_title, 'FontSize', 14, 'FontWeight', 'bold');

exportgraphics(gcf, 'GIRF_Surprise_financial.png', 'Resolution', 600);   
fprintf('Financial Channel plot generated: %s\n', output_filename);