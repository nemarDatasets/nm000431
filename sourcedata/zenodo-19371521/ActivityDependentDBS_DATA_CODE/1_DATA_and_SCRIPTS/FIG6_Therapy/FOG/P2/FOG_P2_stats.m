%% Fig. 6d - In laboratory assessment of freezing of gait (FOG)
% This script quantifies the time required to complete different segments
% of a customized FOG circuit designed to elicit freezing episodes in P2,
% under activity-dependent DBS (aDBS) and standard-of-care DBS (cDBS).
%
% The circuit includes multiple challenging elements such as:
% - sit-to-stand transitions,
% - door passages,
% - turning maneuvers.
%
% For this participant, it:
% 1) loads the time required to complete each segment of the circuit under
%    both therapeutic conditions,
% 2) aggregates trial-wise completion times,
% 3) compares conditions using a paired non-parametric test,
% 4) visualizes the distribution of completion times and trial-to-trial
%    variability.
%
% Input:
% - Time to complete each FOG-triggering segment of the circuit under
%   aDBS and cDBS
%
% Output:
% - Statistical comparison between conditions
% - Boxplot with paired trial-level trajectories
%
% Author: Valeria de Seta
% Date: 10/04/2026
%
% --> Fig. 6d

close all
clear all
clc

%% Initialization
participant_ID = 'P2';

data_folder   = ['DATA',filesep];
saving_folder = ['RESULTS',filesep];

filename = strcat(participant_ID,'_FOG_circuit_Time');

% Create participant-specific output folder if needed
savePath = fullfile(saving_folder,participant_ID);
if ~exist(fullfile(savePath),'dir')
    mkdir(fullfile(savePath));
end

%% Load FOG circuit timing data
load(fullfile(data_folder,participant_ID,filename));

% Identify indices corresponding to each therapeutic condition
ind_cond1 = strcmp(FoG.conditions,'cDBS'); % standard-of-care DBS
ind_cond2 = strcmp(FoG.conditions,'aDBS'); % activity-dependent DBS

% Extract completion times for each condition
FOG_time_cond1 = FoG.time(ind_cond1,:);
FOG_time_cond2 = FoG.time(ind_cond2,:);

%% Aggregate trial-level data across circuit repetitions
% Each condition may include multiple repetitions of the circuit.
% Data are concatenated to obtain a single vector per condition.
cond1_data = [FOG_time_cond1(1,:),FOG_time_cond1(2,:)]';
cond2_data = [FOG_time_cond2(1,:),FOG_time_cond2(2,:)]';

%% Statistical comparison between conditions
% Paired non-parametric comparison (Wilcoxon signed-rank test)
% to assess whether completion times differ across therapies.
[p,h,stats] = signrank(cond1_data,cond2_data);

fprintf('Wilcoxon signed-rank test results:\n');
fprintf('p-value = %.4f\n', p);

if h == 1
    fprintf('Result: Significant difference between conditions\n');
else
    fprintf('Result: No significant difference between conditions\n');
end

fprintf('Signed rank statistic (W) = %d\n', stats.signedrank);

%% Visualization: distribution and paired trial trajectories
figure

% Combine data for boxplot visualization
data = [cond1_data,cond2_data];

% Extract condition labels (order preserved)
conditions = unique(FoG.conditions,'stable');

% Define colors for each condition
colors_box = [0.705882, 0.670588, 0.486274;  % cDBS
              0.537255, 0.443137, 0.690196]; % aDBS

% Boxplot summarizing distribution of completion times
boxplot(data, 'Labels', conditions, 'Colors', colors_box)
hold on

% Overlay paired trajectories across trials
% Each line connects the same trial under both conditions,
% highlighting within-trial changes.
colors = {'b','r','k','b','r','k'};
for i = 1:size(data,1)
    plot([1, 2], data(i,:), '-o', ...
        'LineWidth', 1, ...
        'MarkerSize', 5, ...
        'Color', colors{i}, ...
        'MarkerFaceColor', colors{i});
    hold on
end

% Axis and figure formatting
ylim([2 10])
set(gca, 'XTickLabel',conditions,'FontSize',14);
legend({'Door','Turn','Sit-Stand'})
ylabel('Time (s)')

title_fig = strcat(participant_ID,'-FOG circuit-Time per Trial');
title(title_fig)

box off

%% Save figure
%saveas(gcf,fullfile(savePath,title_fig), 'png')
%print(gcf, fullfile(savePath,title_fig), '-dpdf', '-painters');