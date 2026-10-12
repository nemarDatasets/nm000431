%%  Time to complete repeated walking task under different therapies (in lab)
% This script compares the time required to complete a structured walking
% task under standard-of-care DBS and activity-dependent DBS during in-lab
% assessments.
%
% The task consists of:
% - three consecutive back-and-forth 8 m walks,
% - including turns around a cone,
% - repeated across multiple series and L-DOPA states.
%
% For participant P4, it:
% 1) loads task completion times under both therapeutic conditions,
% 2) performs a paired statistical comparison,
% 3) visualizes group-level means and trial-level variability.
%
% Input:
% - Time to complete the walking task under stdDBS and aDBS
%
% Output:
% - Statistical comparison between conditions
% - Bar plot with individual trial values
%
% Author: Valeria de Seta
% Date: 10/04/2026
%
% --> Extended Data Fig. 10e

close all
clear all
clc

%% Initialization
data_folder   = ['DATA',filesep];
saving_folder = ['RESULTS',filesep];

participant_ID = 'P4';
filename = strcat(participant_ID,'_TimeToCompleteWalkingTask.csv');

% Create output folder if needed
if ~exist(fullfile(saving_folder),'dir')
    mkdir(fullfile(saving_folder));
end

% Define colors for the two conditions
colors = [0.705882, 0.670588, 0.486274;   % stdDBS
          0.537255, 0.443137, 0.690196];  % aDBS

%% Load data
% Table contains paired measurements across series
data = readtable(fullfile(data_folder,filename));

stdDBS = data.stdDBS; % time under standard-of-care DBS
aDBS   = data.aDBS;   % time under activity-dependent DBS

%% Statistical comparison (paired)
% Wilcoxon signed-rank test is used since:
% - samples are paired (same series across conditions),
% - no assumption of normality is required.
[p,h,stats] = signrank(stdDBS,aDBS);

fprintf('Wilcoxon signed-rank test results:\n');
fprintf('p-value = %.4f\n', p);

if h == 1
    fprintf('Result: Significant difference between conditions\n');
else
    fprintf('Result: No significant difference between conditions\n');
end

fprintf('Signed rank statistic (W) = %d\n', stats.signedrank);

%% Visualization
% Compute mean completion time for each condition
mean_stdDBS = mean(stdDBS);
mean_aDBS   = mean(aDBS);

f1 = figure;
hold on;

%% Bar plots (mean values)
bar(1, mean_stdDBS, 0.5, ...
    'FaceColor', colors(1,:), 'FaceAlpha', 0.5);

bar(2, mean_aDBS, 0.5, ...
    'FaceColor', colors(2,:), 'FaceAlpha', 0.5);

%% Overlay individual trial values
% Each dot represents one series (paired across conditions)
scatter(ones(1,length(stdDBS)), stdDBS, 100, ...
    colors(1,:), 'filled');

scatter(ones(1,length(aDBS))*2, aDBS, 100, ...
    colors(2,:), 'filled');

%% Axis formatting
xticks([1 2]);
xticklabels({'stdDBS', 'aDBS'});
ylabel('Time to complete task (s)');

title_fig = strcat(participant_ID,'-TimeToCompleteWalkingTask');
title(title_fig);

ylim([35 46])

% Improve figure aesthetics
set(f1, 'Color', 'white');
set(gca, 'FontSize', 14, 'Box', 'off');
hold off;

% Adjust figure size (vertical emphasis)
set(gcf,'position',[500 100 800 1500])

%% Save outputs
%saveas(gcf, fullfile(saving_folder,title_fig), 'png')
%print(gcf, fullfile(saving_folder,title_fig), '-dpdf', '-painters');