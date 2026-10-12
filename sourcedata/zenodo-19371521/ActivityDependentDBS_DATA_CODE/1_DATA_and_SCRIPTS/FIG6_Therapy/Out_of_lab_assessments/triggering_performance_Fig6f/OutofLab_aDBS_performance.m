%% Fig. 6f - Out-of-laboratory assessment of activity-dependent DBS triggering
% This script quantifies how accurately activity-dependent DBS identified
% locomotor state transitions during out-of-laboratory recordings.
%
% For each participant, it:
% 1) loads all available out-of-lab aDBS performance files,
% 2) pools confusion matrices across recordings,
% 3) computes class-specific and weighted F1-scores,
% 4) extracts detection rates for walking and stationary periods,
% 5) visualizes the pooled confusion matrix for each control hemisphere,
% 6) plots the proportion of correctly and incorrectly detected activities.
%
% Positive class  = Walking
% Negative class  = Stationary
%
% Output:
% - Confusion matrices summarizing pooled triggering performance
% - Stacked bar plots showing correct versus incorrect activity detection
%
% Author: Valeria de Seta
% Date: 10/04/2026
%
% --> Fig. 6f

close all
clear all
clc

%% Initialization
participants = {'P1','P2','P3','P4'};

% Hemisphere(s) used to drive aDBS adaptations in each participant.
% Some participants were controlled unilaterally, others bilaterally.
Control_channels = {{'LEFT'},{'LEFT','RIGHT'},{'RIGHT'},{'LEFT'}};

data_folder   = ['DATA',filesep];
saving_folder = ['RESULTS',filesep];

%% Loop across participants
for p = 1:length(participants)

    participant_ID = participants{p};
    LFP_channels   = Control_channels{p};

    % Create participant-specific output folder if it does not already exist
    savePath = fullfile(saving_folder,participant_ID);
    if ~exist(fullfile(savePath),'dir')
        mkdir(fullfile(savePath));
    end

    %% Load all out-of-laboratory performance files for this participant
    files = dir([data_folder,participant_ID,filesep,'*aDBS_performance*']);

    % Containers to aggregate performance across recordings
    CM_all_recs         = []; % confusion matrices
    F1_score_all_recs   = []; % class-specific F1-scores
    F1_score_w_all_recs = []; % weighted F1-scores
    N_pos_all_recs      = []; % number of walking samples
    N_neg_all_recs      = []; % number of stationary samples

    %% Aggregate performance across all available recordings
    % Positive class : Walking
    % Negative class : Stationary
    for r = 1:length(files)

        load([data_folder,participant_ID,filesep,files(r).name])

        CM_all_recs(:,:,:,r)         = aDBS_performance.CM;
        F1_score_all_recs(:,r)       = aDBS_performance.F1score;
        F1_score_w_all_recs(:,r)     = aDBS_performance.F1score_w;
        N_pos_all_recs(:,r)          = aDBS_performance.Npos;
        N_neg_all_recs(:,r)          = aDBS_performance.Nneg;
    end

    %% Pool confusion matrices and recompute summary metrics
    % Pooling across recordings provides a global estimate of triggering
    % performance during out-of-laboratory use.
    CM = sum(CM_all_recs,4);

    % Mean scores across recordings
    F1_score_mean = mean(F1_score_all_recs,1);
    F1_score_w2   = mean(F1_score_w_all_recs,2);

    % Total number of positive and negative samples across recordings
    Npos = sum(N_pos_all_recs);
    Nneg = sum(N_neg_all_recs);

    % Extract pooled confusion matrix entries for each control channel
    TP = squeeze(CM(1,1,:))'; % walking correctly detected as walking
    TN = squeeze(CM(2,2,:))'; % stationary correctly detected as stationary
    FN = squeeze(CM(1,2,:))'; % walking misclassified as stationary
    FP = squeeze(CM(2,1,:))'; % stationary misclassified as walking

    % Recompute class-specific F1-scores from pooled counts
    F1score_p = 2*TP./(2*TP+FP+FN); % walking detection performance
    F1score_n = 2*TN./(2*TN+FP+FN); % stationary detection performance

    % Weighted F1-score accounting for class prevalence
    F1score_w2 = (Npos*F1score_p + Nneg*F1score_n)/(Npos+Nneg);

    % Detection rates (in %)
    TPR = TP./Npos*100; % true positive rate: walking detection
    TNR = TN./Nneg*100; % true negative rate: stationary detection

    %% Visualize pooled confusion matrix for each control hemisphere
    for ch = 1:length(LFP_channels)

        figure, set(gcf,'position',[327   495   560   420])
        channel = LFP_channels{ch};

        % Identify the corresponding channel in the saved performance structure
        ch_idx = contains(aDBS_performance.channels_names,channel);

        % Row-normalized confusion matrix:
        % each row sums to 100%, facilitating interpretation of detection accuracy
        cm = confusionchart(CM(:,:,ch_idx), {'Walking', 'Stationary'}, ...
            'Normalization', 'row-normalized');

        cm.XLabel = 'Predicted Class';
        cm.YLabel = 'True Class';
        cm.FontSize = 14;
        cm.FontName = 'Arial';
        cm.Title = strcat(participant_ID,'-',channel,...
            ' wF1=',num2str(round((F1score_w2(ch_idx)*100),2)),'%');

        cm.DiagonalColor    = 'k';
        cm.OffDiagonalColor = 'k';
        cm.RowSummary       = 'off';
        cm.ColumnSummary    = 'off';

        % Save pooled confusion matrix
        title_fig = strcat(participant_ID,'_Out-of-Lab_',channel,'_CM_all');
        saveas(gcf,fullfile(savePath,title_fig),'fig')
        saveas(gcf,fullfile(savePath,title_fig),'png')
        clear title_fig
    end

    %% Visualize proportion of correctly and incorrectly detected activities
    for ch = 1:length(LFP_channels)

        channel = LFP_channels{ch};
        ch_idx  = contains(aDBS_performance.channels_names,channel);

        % For walking:
        %   correctly detected   = TPR
        %   incorrectly detected = 100 - TPR
        %
        % For stationary:
        %   correctly detected   = TNR
        %   incorrectly detected = 100 - TNR
        data = [TPR(ch_idx)      100-TPR(ch_idx); ...
                100-TNR(ch_idx)  TNR(ch_idx)];

        LocomotorConditions = {'Walking', 'Stationary'};

        % Ag: stimulation amplitude optimized for gait deficits
        % Ac: stimulation amplitude optimized for cardinal motor deficits
        StimConditions = {'Ag', 'Ac'};

        figure, set(gcf,'position',[888   495   560   420])
        b = bar(data, 'stacked');

        b(1).FaceColor = [0.537255, 0.443137, 0.690196]; % Ag
        b(2).FaceColor = [0.705882, 0.670588, 0.486274]; % Ac

        set(gca, 'XTickLabel', LocomotorConditions, 'FontSize', 14);
        ylabel('Detection of activities (%)', 'FontSize', 14);
        legend(StimConditions, 'Location', 'northoutside', ...
            'Orientation', 'horizontal', 'FontSize', 12);

        title_fig = strcat(participant_ID,'-aDBS-Proportion-',channel);
        title(title_fig)

        grid on;
        box off;

        % Save stacked proportion plot
        saveas(gcf,fullfile(savePath,title_fig),'fig')
        saveas(gcf,fullfile(savePath,title_fig),'pdf')
        clear title_fig
        %%
        disp(['Paused after participant ', participant_ID, ' — continuing...'])
        pause(1)
    end
end