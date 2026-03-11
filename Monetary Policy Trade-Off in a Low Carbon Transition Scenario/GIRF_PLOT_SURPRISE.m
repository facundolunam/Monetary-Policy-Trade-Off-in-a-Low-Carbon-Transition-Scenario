%% ========================================================================
%  PLOT COMPARISON: 5 RULES (IRF OVERLAY) - COLORBLIND FRIENDLY
%  ========================================================================
clear; clc; close all;

% -------------------------------------------------------------------------
% 1. CONFIGURE INPUTS
% -------------------------------------------------------------------------
% File names (Must match exactly what the Generator script saved)
files = {
    'GIRF_Standard_Welfare.mat';
    'GIRF_Standard_CBLoss.mat';
    'GIRF_Augmented_Welfare.mat';
    'GIRF_Augmented_CBLoss.mat';
    'GIRF_Traditional_SW.mat'  % <--- NEW SCENARIO
};

% Legend Labels
labels = {
    'Std (Max Welfare)';
    'Std (Min L_{CB})';
    'Aug (Max Welfare)';
    'Aug (Min L_{CB})';
    'Traditional (SW 2007)'    % <--- NEW LABEL
};

plot_title_real = 'Impulse Responses: Standard vs. Augmented vs. Traditional Rules';
plot_title_fin  = 'Financial Transmission: Asset Stranding & Credit Spreads';

% -------------------------------------------------------------------------
% 2. COLOR PALETTE (Okabe-Ito + Distinct Benchmark)
% -------------------------------------------------------------------------
% 1. Black (Std Welfare)
% 2. Sky Blue (Std Loss)
% 3. Vermilion (Aug Welfare - HERO)
% 4. Bluish Green (Aug Loss)
% 5. Purple (Traditional SW) - Distinct benchmark color
colors = [
    0.00, 0.00, 0.00; % Black
    0.35, 0.70, 0.90; % Sky Blue
    0.85, 0.33, 0.10; % Vermilion (Red-Orange)
    0.00, 0.62, 0.45; % Bluish Green
    0.49, 0.18, 0.56  % Purple (Traditional)
];

% Line Styles: Traditional gets ':' (dotted) for contrast
styles = {'-', '--', '-', '-.', ':'}; 

% Line Widths: Highlight Aug Welfare (Hero) & Traditional (Benchmark)
widths = [1.5, 1.5, 2.5, 1.5, 2.0]; 

% -------------------------------------------------------------------------
% 3. LOAD DATA
% -------------------------------------------------------------------------
num_scenarios = length(files);
data = cell(num_scenarios, 1);
min_T = inf;

for k = 1:num_scenarios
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
% 4. PLOT 1: REAL ECONOMY
% -------------------------------------------------------------------------
vars_plot_real = {'y', 'c', 'i', 'pi', 'r', 'e', 'yB', 'pB', 'yG'}; 
titleMap = containers.Map();
titleMap('y')='Output'; titleMap('c')='Consumption'; titleMap('i')='Investment';
titleMap('pi')='Inflation'; titleMap('r')='Nominal Rate'; titleMap('e')='Emissions';
titleMap('yB')='Brown Output'; titleMap('pB')='Price Brown Goods'; titleMap('yG')='Green Output';

create_plot(data, vars_plot_real, titleMap, t_axis, colors, styles, widths, labels, plot_title_real, 'GIRF_Real_Surprise.png', 3, 3);

% -------------------------------------------------------------------------
% 5. PLOT 2: FINANCIAL CHANNEL
% -------------------------------------------------------------------------
vars_plot_fin = {'qB', 'qG', 'n', 'lev', 'spB', 'spG'}; 
titleMapFin = containers.Map();
titleMapFin('qB')  = 'Price of Brown Capital (Tobin Q)';
titleMapFin('qG')  = 'Price of Green Capital (Tobin Q)';
titleMapFin('n')   = 'Bank Net Worth';
titleMapFin('lev') = 'Bank Leverage';
titleMapFin('spB') = 'Brown Credit Spread';
titleMapFin('spG') = 'Green Credit Spread';

create_plot(data, vars_plot_fin, titleMapFin, t_axis, colors, styles, widths, labels, plot_title_fin, 'GIRF_Financial_Surprise.png', 2, 3);

fprintf('All plots generated successfully.\n');

%% ========================================================================
%  GENERIC PLOTTING FUNCTION
% ========================================================================
function create_plot(data, vars_plot, titleMap, t_axis, colors, styles, widths, labels, main_title, filename, nrows, ncols)
    
    figure('Name', main_title, 'Color','w', 'Position', [100 100 1200 800]);
    h_leg = [];
    num_scenarios = length(data);
    
    for j = 1:length(vars_plot)
        var_name = vars_plot{j};
        subplot(nrows, ncols, j); hold on;
        
        for k = 1:num_scenarios
            D = data{k};
            idx = find(strcmp(D.vars, var_name), 1);
            
            if ~isempty(idx)
                y_path = D.mean(1:length(t_axis), idx);
                
                hp = plot(t_axis, y_path, styles{k}, ...
                    'Color', colors(k,:), ...
                    'LineWidth', widths(k));
                
                if j == 1
                    h_leg = [h_leg; hp];
                end
            end
        end
        
        % Styling
        grid on; box on;
        xlim([0, length(t_axis)-1]);
        yline(0, 'Color', [0.6 0.6 0.6], 'LineWidth', 0.5, 'HandleVisibility', 'off');
        
        % Titles
        if isKey(titleMap, var_name)
            title(titleMap(var_name), 'Interpreter', 'latex', 'FontSize', 11, 'FontWeight', 'bold');
        else
            title(var_name, 'Interpreter', 'none');
        end
        
        % Y-Labels
        if ismember(var_name, {'pi', 'r', 'spB', 'spG'})
            ylabel('Ann. %', 'FontSize', 9);
        else
            ylabel('% Dev', 'FontSize', 9);
        end
        
        hold off;
    end
    
    % Shared Legend
    lgd = legend(h_leg, labels, ...
        'Orientation', 'horizontal', ...
        'Position', [0.5 0.02 0.05 0.05], ...
        'Interpreter', 'tex', ...
        'FontSize', 10, ...
        'Box', 'on');
    set(lgd, 'Units', 'normalized');
    p = get(lgd, 'Position');
    set(lgd, 'Position', [0.5 - p(3)/2, 0.02, p(3), p(4)]);
    
    sgtitle(main_title, 'FontSize', 14, 'FontWeight', 'bold');
    
    exportgraphics(gcf, filename, 'Resolution', 300);
end