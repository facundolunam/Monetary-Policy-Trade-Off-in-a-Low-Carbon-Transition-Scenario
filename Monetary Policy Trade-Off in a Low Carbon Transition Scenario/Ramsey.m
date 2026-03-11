%% ========================================================================
%  COMPUTE RAMSEY BENCHMARK (Order=1, Stabilization)
%  ========================================================================
clear; clc; close all;

base_mod = 'Model.mod';

% 1. Define the Objective: MINIMIZE LOSS
% We use the negative sign because the planner MAXIMIZES.
% This matches your L_CB definition: pi^2 + 1.042*y^2 + 0.077*dr^2
% The presence of 'pidev' fixes the Blanchard-Kahn error.
ramsey_objective = '-(pidev^2 + 1.042*y_gap^2 + 0.077*dr^2)'; 

%% 2. Generate Model_Ramsey.mod
base_code = fileread(base_mod);

% A. Remove the Taylor Rule (Delete lines with 'phipi')
new_code = regexprep(base_code, '(?m)^.*phipi.*$;', '// Taylor Rule Removed');

% B. Add Ramsey Block (Hardcoded Beta = 0.99)
% We use order=1, which is standard for Ramsey stabilization problems.
ramsey_block = [...
    char(10) '// --- RAMSEY POLICY BLOCK ---' char(10) ...
    'planner_objective ' ramsey_objective ';' char(10) ...
    'ramsey_model(planner_discount=0.99, instruments=(r));' char(10) ...
    'stoch_simul(order=1, irf=0, nograph);' char(10) ...
    ];

fid = fopen('Model_Ramsey.mod', 'w');
fprintf(fid, '%s%s', new_code, ramsey_block);
fclose(fid);

fprintf('Model_Ramsey.mod created. Running Dynare...\n');

%% 3. Run and Extract Results
try
    evalc('dynare Model_Ramsey noclearall nolog nograph;');
    
    % 4. Extract the Ramsey Loss Value
    % Dynare stores the value of the objective function here.
    % We negate it back to get the positive Loss.
    Ramsey_Loss = -oo_.planner_objective_value(1);
    
    fprintf('\n========================================\n');
    fprintf('  RAMSEY BENCHMARK RESULTS\n');
    fprintf('========================================\n');
    fprintf('Ramsey Minimum Loss: %.6f\n', Ramsey_Loss);
    
    save('Ramsey_Benchmark.mat', 'Ramsey_Loss');
    
catch ME
    fprintf('Ramsey Failed: %s\n', ME.message);
    disp(ME.stack(1));
end