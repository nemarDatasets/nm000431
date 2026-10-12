%% Out-of-laboratory gait assessment under activity-dependent aDBS vs beta-based aDBS
% This script analyzes gait parameters extracted from Nushu sensorized
% shoes in participant P4 during a continuous walking task performed over
% multiple laps of a ~400 m loop.
%
% For this participant, it:
% 1) loads gait parameters across all recorded laps,
% 2) extracts gait features from the affected side,
% 3) visualizes the distribution of each gait parameter across laps,
% 4) optionally removes transient gait cycles (start/end),
% 5) generates boxplots summarizing lap-to-lap variability.
%
% Input:
% - Gait parameters extracted from Nushu shoes across multiple laps
%
% Output:
% - Boxplots showing the distribution of gait parameters across laps
%
% Author: Valeria de Seta
% Date: 09/04/2026
%
% --> Extended Data Figure 10g

close all
clear all
clc

addpath(genpath('src/'))

%% Initialization

participant_ID = 'P4';
affected_side  = 'R'; % analysis performed on the affected limb

toSave = false;

saving_folder = ['RESULTS',filesep];
savePath = fullfile(saving_folder,participant_ID);

% Create output folder if needed
if ~exist(fullfile(savePath),'dir')
    mkdir(fullfile(savePath));
end

%% Load gait parameter data across all laps
% Data contain gait features extracted for each lap of the continuous
% walking task.
filename = strcat(participant_ID,'_Nushu_gait_parameters_AllLaps');
load(fullfile('DATA',filename))

%% Extract gait parameters to analyze
% Skip the first column (typically identifiers) and retain feature names
parameters     = gait_params_table(1).(affected_side).Properties.VariableNames;
parameters2use = parameters(2:end);

%% Plot settings
plot_box        = true;  % display boxplots for each lap
plot_scatter    = false; % do not overlay individual gait cycles
rmv_first_last  = true;  % remove initial and final gait cycles (transients)

%% Plot gait parameter distributions across laps
% The function generates one figure per gait parameter.
% To improve visualization, figures are slightly shifted so they do not overlap.

figOffset = 0; % initialize offset counter

for k = 1 %length(parameters2use)

    % Call plotting function for one parameter at a time
    [N_gait_cycles] = plot_gaitParams_recordings( ...
        gait_params_table, info_table, parameters2use(k), ...
        plot_box, plot_scatter, rmv_first_last, [], toSave, savePath);

    % Shift current figure position (few mm equivalent in pixels)
    fig = gcf;
    offset = figOffset * 20; % ~small displacement
    set(fig, 'Position', [400 + offset, 400 - offset, 800, 400]);

    figOffset = figOffset + 1;

end