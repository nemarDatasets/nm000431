%% ========================================================================
% Figure 5d: Therapy-specific spectral features and decoder outputs
% -------------------------------------------------------------------------
% This script visualizes:
%   1) Frequency-domain features used by the decoder (feature importance)
%   2) Decoder performance via confusion matrices (cross-validation)
%
% The goal is to illustrate how therapy-specific neural features
% (e.g., OFF vs ON medication) can guide activity-dependent DBS strategies
% for gait in Parkinson’s disease.
%
% For each participant:
%   - Plot spectral features (OFF, ON, or BOTH)
%   - Display confusion matrices for left and right hemispheres
%
% --> Fig. 5d
% ========================================================================

clc; clear; close all;
warning off
addpath('src/')

%% --- Define data paths and parameters

basePath   = ['DATA', filesep, 'P'];   % Base directory for participant data
IDs        = [1 2 3 4];                % Participant IDs

% Condition per participant:
%   0 = OFF medication
%   1 = ON medication
%   2 = BOTH (compare OFF vs ON)
conditions = [1 0 2 2];

% Colors for plotting (OFF / ON)
colors = {'#fa525b', '#8971b0'};


%% ========================================================================
% Loop over participants
% ========================================================================

for i = 4  % (currently only plotting participant 4; change to 1:length(IDs))

    % --- Path to feature and classifier outputs
    idPath = fullfile([basePath, num2str(IDs(i))], 'Features');

    figure; hold on;

    %% --- Select visualization depending on therapy condition
    switch conditions(i)

        % ---------------------------------------------------------------
        case 0  % OFF medication only
        % ---------------------------------------------------------------
            
            % Plot spectral features (OFF)
            plotFeatures(idPath, 'good_features', colors{1});
            
            % Plot confusion matrices (cross-validation)
            plotCM(idPath, 'cv_result', 245, colors{1}, 'Left Hem');
            plotCM(idPath, 'cv_result', 246, colors{1}, 'Right Hem');
            
            % Add legend to feature plot
            subplot(2,4,[3 4])
            legend('MED OFF','MED')


        % ---------------------------------------------------------------
        case 1  % ON medication only
        % ---------------------------------------------------------------
            
            % Plot spectral features (ON)
            plotFeatures(idPath, 'good_features_ON', colors{2});
            
            % Plot confusion matrices (cross-validation)
            plotCM(idPath, 'cv_result_ON', 247, colors{2}, 'Left Hem');
            plotCM(idPath, 'cv_result_ON', 248, colors{2}, 'Right Hem');
            
            % Add legend
            subplot(2,4,[3 4])
            legend('MED OFF','MED')


        % ---------------------------------------------------------------
        case 2  % BOTH conditions (OFF vs ON comparison)
        % ---------------------------------------------------------------
            
            % Plot OFF features
            plotFeatures(idPath, 'good_features', colors{1});
            hold on;
            
            % Overlay ON features
            plotFeatures(idPath, 'good_features_ON', colors{2});
            
            % Legend for comparison
            subplot(2,4,[3 4])
            legend('MED OFF','MED')
            
            % Plot confusion matrices for both conditions
            plotCM(idPath, 'cv_result',     245, colors{1}, 'Left Hem');
            plotCM(idPath, 'cv_result',     246, colors{1}, 'Right Hem');
            plotCM(idPath, 'cv_result_ON',  247, colors{2}, 'Left Hem');
            plotCM(idPath, 'cv_result_ON',  248, colors{2}, 'Right Hem');
    end

    %% --- Figure formatting
    set(gcf, 'position', [372 368 1024 443]);

end