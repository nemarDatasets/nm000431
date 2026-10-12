%% Gait Analysis: EMG envelopes during walking
% Computes and visualizes EMG activation profiles across gait cycles for the
% most affected hemibody in participant P4, comparing standard-of-care DBS
% and activity-dependent DBS across L-DOPA timepoints.
%
% Data correspond to the last two series of repeated 8 m walking trials with turns,
% used to assess endurance.
%
% INPUT: EMG envelopes segmented into gait cycles from sensors placed on the
% most affected side.
%
% Author: Valeria de Seta (10/04/2026)
%
% --> ExtFig 10d/9d and Fig 6b

close all
clear all
clc
addpath(['src',filesep])

%% Initialization
data_folder = ['DATA',filesep];
saving_folder = ['RESULTS',filesep];

participant_ID = 'P4';
timepoints = {'T1','T2','T3'}; % L-DOPA cycle timepoints

% Create results folder if it does not exist
if ~exist(fullfile(saving_folder),'dir')
    mkdir(fullfile(saving_folder));
end

%% Loop over L-DOPA timepoints
for t = 1:length(timepoints)
    
    disp(['--- Processing timepoint: ' timepoints{t} ' ---'])
    
    % Load EMG data for current timepoint
    filename = strcat(participant_ID,'_EMG_',timepoints{t},'_assessment_LastSeries');
    load(fullfile(data_folder,filename))
    
    % Extract EMG envelopes for both therapeutic conditions
    EMG_cond{1} = EMG.stdDBS; % Standard-of-care DBS
    EMG_cond{2} = EMG.aDBS;   % Activity-dependent DBS
    
    % Color scheme for plotting
    colors = EMG.notes.colors;
    
    %% Plot median EMG envelopes across gait cycles
    figure
    
    % Y-axis limits for each muscle channel
    lim = [0.04,0.065,0.05,0.02,0.035]; 
    
    i = 1;
    
    % Loop over conditions (stdDBS vs aDBS)
    for r = 1:length(EMG_cond)
        
        EMG_GC = EMG_cond{r}; % [channels x timepoints x gait cycles]
        
        % Normalized gait cycle (0–100%)
        t_GC = linspace(0,100,size(EMG_GC,2));
        
        % Loop over EMG channels (muscles)
        for m = 1:length(EMG.channelNames)
            subplot(5,1,m)
            
            % Plot mean ± SEM across gait cycles
            [lineOut1(1), fillOut_Task1] = semedshade( ...
                squeeze(EMG_GC(m,:,:))', .5, colors(i,:), t_GC); 
            
            title(EMG.channelNames{m})
            
            % Axis formatting
            if m == length(EMG.channelNames)
                xlabel('Gait cycle (%)')
            end
            xticks([0:20:100])
            ylabel('EMG (mV)')
            ylim([0, lim(m)])
            box off
            hold on
        end
        
        i = i+1;
    end
       
    % Figure title and formatting
    title_fig = strcat('EMGenv-aDBS-vs-stdDBS-',timepoints{t});
    set(gcf,'position',[500   100  350   1500])
    
    % Save figure
    %saveas(gcf, fullfile(saving_folder,title_fig), 'fig')
    %saveas(gcf, fullfile(saving_folder,title_fig), 'png')
end