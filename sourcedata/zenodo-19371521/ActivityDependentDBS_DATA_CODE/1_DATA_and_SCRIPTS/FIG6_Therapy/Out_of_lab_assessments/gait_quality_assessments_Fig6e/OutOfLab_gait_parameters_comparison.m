%% Out-of-laboratory gait quality assessment with Nushu sensorized shoes
% This script compares gait quality between activity-dependent DBS and the
% participant's standard-of-care therapy during out-of-laboratory sessions,
% using gait parameters extracted from Nushu sensorized shoes.
%
% For each participant, it:
% 1) loads gait parameter tables for the two therapeutic conditions,
% 2) balances the number of gait cycles across conditions when the mismatch
%    exceeds a predefined tolerance,
% 3) compares gait parameters between conditions,
% 4) applies Bonferroni correction across Nushu-derived gait metrics,
% 5) generates radar plots summarizing the gait profile under each therapy,
% 6) saves statistical results and radar plot data.
%
% Input:
% - Gait parameters extracted from Nushu shoes during activity-dependent DBS
%   and standard-of-care DBS during out-of-laboratory assessments
%
% Output:
% - Statistical comparison of gait parameters across therapies
% - Radar plots summarizing therapy-dependent gait profiles
%
% Author: Valeria de Seta
% Date: 09/04/2026
%
% --> Fig. 6e

close all
clear all
clc
addpath(['src',filesep])

%% Initialization
participants  = {'P1','P2','P3','P4'};
affected_side = {'R','L','R','R'}; % clinically more affected leg

toSave_flag = false;
saveFolder  = ['RESULTS',filesep];

%% Loop across participants
for p = 1:length(participants)

    participant_ID = participants{p};
    as             = affected_side{p}; % affected leg
    savePath       = [saveFolder,participant_ID,filesep];

    % Create participant-specific output folder if needed
    if ~exist(fullfile(savePath),'dir')
        mkdir(fullfile(savePath));
    end

    %% Load gait parameter table for the current participant
    % P4 was analyzed from the second lap and compared against standard-aDBS,
    % whereas the other participants were compared against continuous DBS.
    if strcmp(participant_ID,'P4')
        filename = strcat(participant_ID,'_Nushu_gait_parameters_2ndlap');
        ref_cond = 'std-aDBS'; % standard-of-care reference condition
    else
        filename = strcat(participant_ID,'_Nushu_gait_parameters');
        ref_cond = 'cDBS';     % standard-of-care reference condition
    end

    load(['DATA',filesep,filename])

    %% 1. Balance the number of gait cycles across conditions
    % To reduce bias from unequal sampling, gait cycles are balanced when
    % the number of available cycles differs by more than 25% of the
    % smaller sample size.
    rng(0)
    fn = fieldnames(gait_params_table);

    for f = 1:numel(fn)

        cond1 = gait_params_table(1).(fn{f});
        cond2 = gait_params_table(2).(fn{f});

        len1 = height(cond1);
        len2 = height(cond2);

        minLen = min(len1, len2);
        tol    = 0.25 * minLen; % tolerated mismatch = 25%

        if abs(len1 - len2) > tol

            % Keep the larger condition only slightly above the smaller one
            % (minimum length + 25%) to improve comparability.
            targetLen = round(minLen + tol);

            if len1 > len2
                idx = randperm(len1, targetLen);
                gait_params_table(1).(fn{f}) = cond1(idx, :);
            else
                idx = randperm(len2, targetLen);
                gait_params_table(2).(fn{f}) = cond2(idx, :);
            end
        end
    end

    %% 2. Compare gait parameters between aDBS and standard-of-care DBS
    % Nushu-derived gait parameters are compared between therapeutic
    % conditions using the affected side as the reference limb.
    parameters     = gait_params_table(1).R.Properties.VariableNames;
    parameters2use = parameters(2:end);

    p_value        = 0.05;
    test           = 'ttest';
    plot_box       = true;
    plot_scatter   = true;
    rmv_first_last = true;

    [table_pval,stat_struct_allpar,N_gait_cycles] = ...
        plot_gaitParams_conditions(gait_params_table,info_table, ...
        parameters2use, as, p_value, test, plot_box, plot_scatter, ...
        rmv_first_last, [], toSave_flag, savePath);

    pause()

    %% 3. Correct for multiple comparisons
    % Bonferroni correction across the 9 Nushu gait parameters.
    N_par = 9;
    table_pval_corr = array2table(table_pval{:,:} * N_par, ...
        'VariableNames', table_pval.Properties.VariableNames);

    %% Save statistical results
    save(fullfile(savePath,[participant_ID,'_pval_NushuParams_ttest.mat']), ...
        'table_pval','table_pval_corr','stat_struct_allpar', ...
        'N_gait_cycles','info_table')

    if( toSave_flag )
        writetable(table_pval_corr, strcat(participant_ID,'.csv'))
    end

    %% 4. Generate radar plot summarizing gait profile under both therapies
    close all

    % Re-extract parameters from the affected side
    parameters     = gait_params_table(1).(as).Properties.VariableNames;
    parameters2use = parameters(2:end);

    % Radar plot settings
    rmv_first_last = true;
    lim_tag        = 'IQR';
    std_flag       = 1;
    avg_type       = 'mean';

    [data_all,diff_mean,diff_std] = plot_radar_conditions( ...
        gait_params_table, info_table, parameters2use, as, ...
        rmv_first_last, savePath, ref_cond, lim_tag, std_flag, avg_type);

    %% Save radar plot data
    if( toSave_flag )
        save(fullfile(savePath,[participant_ID,'_data_radarplot.mat']), 'data_all')
    end

    %% Pause
    disp(['Paused after ', participant_ID, ' Nushu analysis — continuing...'])
    pause()
end % loop on participants