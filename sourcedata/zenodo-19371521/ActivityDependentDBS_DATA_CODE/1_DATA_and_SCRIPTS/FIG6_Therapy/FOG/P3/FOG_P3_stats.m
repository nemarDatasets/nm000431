%% --- OVERVIEW
% This script computes freezing of gait (FOG) across interleaved trials 
% performed under standard-of-care DBS (cDBS) and activity-dependent DBS 
% in participant P3 during repeated FOG circuit tasks. For each trial, 
% the percentage of time spent in FOG is calculated, grouped by condition, 
% and compared using non-parametric statistics.

%% %%%%%%% LOAD

clc
load T_FOG.mat

%% --- COMPUTE % TIME IN FOG PER RUN

% Initialize array to store percentage of time in FOG per run
% Columns:
% 1 = % time in FOG (FOG duration / total trial duration)
% 2 = DBS condition (0 = cDBS, 1 = aDBS)
ALL_PERC_FOG = [];

% Identify unique runs
U_files = unique(D_FOG(:,5));  % column 5 = run number

% Loop over runs to compute %FOG per run
for i = 1:length(U_files)
    
    % Find all FOG events belonging to this run
    idx = find(D_FOG(:,5) == U_files(i));
    
    % Compute total FOG duration within the run
    total_FOG_time = sum(D_FOG(idx,3));   % column 3 = FOG duration
    
    % Extract total duration of the run (same for all rows in that run)
    total_run_time = unique(D_FOG(idx,4)); % column 4 = full trial duration
    
    % Extract DBS condition (0 = cDBS, 1 = aDBS)
    DBS_type = unique(D_FOG(idx,6));
    
    % Compute percentage of time in FOG for this run
    ALL_PERC_FOG = [ALL_PERC_FOG; ...
        [total_FOG_time / total_run_time, DBS_type]];
end


T_FOGperc = array2table(ALL_PERC_FOG, ...
    'VariableNames', {'Percentage_FOG', 'Condition'});
T_FOGperc.Condition = categorical(T_FOGperc.Condition, ...
    [0 1], {'cDBS','act-dep DBS'});
disp(T_FOGperc)

N_cDBS = sum(T_FOGperc.Condition == 'cDBS');
N_aDBS = sum(T_FOGperc.Condition == 'act-dep DBS');

fprintf('cDBS: %d trials\n', N_cDBS);
fprintf('aDBS: %d trials\n', N_aDBS);

%% --- SPLIT DATA BY DBS CONDITION

% Extract %FOG values for each condition
D_cDBS = ALL_PERC_FOG(ALL_PERC_FOG(:,2) == 0, 1); 
N_cDBS = length(D_cDBS);

D_aDBS = ALL_PERC_FOG(ALL_PERC_FOG(:,2) == 1, 1); 
N_aDBS = length(D_aDBS);


%% --- PREPARE DATA FOR BOX PLOT

% Create matrix with NaNs to align group sizes
D_all = nan(max(N_cDBS, N_aDBS), 2);

% Fill columns with each condition
D_all(1:N_cDBS,1) = D_cDBS;   % Column 1 = cDBS
D_all(1:N_aDBS,2) = D_aDBS;   % Column 2 = aDBS


%% --- VISUALIZATION

figure;

% Boxplot
boxplot(ALL_PERC_FOG(:,1), ALL_PERC_FOG(:,2))
hold on

% Overlay individual data points (with jitter)
x = ALL_PERC_FOG(:,2); % group labels (0 / 1)
y = ALL_PERC_FOG(:,1); % %FOG values

% Add small horizontal jitter for visibility
jitter = (rand(size(x)) - 0.5) * 0.2;

scatter(x + 1 + jitter, y, 40, 'k', 'filled', 'MarkerFaceAlpha', 0.6)

% Labels
ylabel('% time in FOG')
xlabel('DBS condition')

% Optional: nicer x-axis labels
set(gca, 'XTick', [1 2], 'XTickLabel', {'cDBS','activity-dependent DBS'},'fontsize',16)



%% --- NON-PARAMETRIC COMPARISON (Wilcoxon rank-sum test)

% Extract groups
D_cDBS = ALL_PERC_FOG(ALL_PERC_FOG(:,2) == 0, 1);
D_aDBS = ALL_PERC_FOG(ALL_PERC_FOG(:,2) == 1, 1);

% Two-sided Wilcoxon rank-sum test (unpaired)
[p, h, stats] = ranksum(D_cDBS, D_aDBS, 'tail', 'both');

% Extract test statistic (rank sum)
W = stats.ranksum;

% Display results
fprintf('Wilcoxon rank-sum test: W = %.3f, p = %.4f\n', W, p);



