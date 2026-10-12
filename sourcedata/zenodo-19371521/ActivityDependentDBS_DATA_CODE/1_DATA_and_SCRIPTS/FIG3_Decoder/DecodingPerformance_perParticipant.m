%% ========================================================================
% Plot decoding performance and feature importance (per participant)
% -------------------------------------------------------------------------
% This script:
%   - Loads cross-validation results of locomotor state decoders
%   - Extracts and plots confusion matrices (OFF vs ON DBS)
%   - Computes F1-scores for each participant
%   - Visualizes feature importance (frequency contributions) for
%     left and right hemispheres
%
% Conditions:
%   OFF = no stimulation
%   ON  = standard-of-care DBS
%
% Outputs:
%   - Confusion matrices (row-normalized)
%   - Feature importance curves across frequency bands
%
% --> Fig 3b,c + Supp.Fig 3
% ========================================================================

clc; clear; close all

%% --- Define data path and cohort
Path = ['DATA', filesep, 'PD'];

% Participant IDs (mapped to dataset structure)
new_ID = [1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 21];

% Store F1-scores across participants
F1_OFF = [];
F1_ON  = [];


%% ========================================================================
% Loop over participants
% ========================================================================
for i = 1:length(new_ID)

    name = ['PD ', num2str(new_ID(i))];
    figure()

    %% --- Loop over conditions: OFF (1) vs ON DBS (2)
    for j = 1:2

        % Load classifier cross-validation results (text file)
        if j == 1
            textData = fileread([Path, num2str(new_ID(i)), filesep, ...
                'classifier_OFF', filesep, 'cv_result.txt']);
        else
            textData = fileread([Path, num2str(new_ID(i)), filesep, ...
                'classifier_ON', filesep, 'cv_result.txt']);
        end


        %% --- Extract confusion matrix from text
        startIdx = strfind(textData, 'Confusion Matrix');

        % Extract portion containing confusion matrix
        confMatStr = extractBetween(textData, startIdx, startIdx + 210);

        % Split into lines and keep relevant rows
        lines = split(confMatStr{1}, newline);
        dataLines = lines(contains(lines, {'0.',' REST',' WALK',' STAND'}) & ...
                          cellfun(@(c) any(isstrprop(c,'digit')), lines));

        % Convert extracted text into numeric matrix
        confusionMatrix = [];
        for k = 1:length(dataLines)
            nums = regexp(dataLines{k}, '\d\.\d+', 'match');
            nums = str2double(nums);
            confusionMatrix = [confusionMatrix; nums];
        end


        %% --- Plot confusion matrix
        classNames = {'REST','WALK','STAND'};

        if j == 1
            subplot(231)   % OFF
        else
            subplot(234)   % ON
        end

        cm = confusionchart(round(confusionMatrix*100), classNames);

        % Styling
        cm.DiagonalColor    = 'k';
        cm.OffDiagonalColor = 'k';

        % Normalize by rows (recall-based normalization)
        CM = cm.NormalizedValues;
        cm.Normalization = 'row-normalized';


        %% --- Compute F1-score (macro-average across classes)

        % REST
        Recall    = CM(1,1) / sum(CM(1,:));
        Precision = CM(1,1) / sum(CM(:,1));
        F1_1 = 2 * Recall * Precision / (Recall + Precision);

        % WALK
        Recall    = CM(2,2) / sum(CM(2,:));
        Precision = CM(2,2) / sum(CM(:,2));
        F1_2 = 2 * Recall * Precision / (Recall + Precision);

        % STAND
        Recall    = CM(3,3) / sum(CM(3,:));
        Precision = CM(3,3) / sum(CM(:,3));
        F1_3 = 2 * Recall * Precision / (Recall + Precision);

        % Macro-average F1
        F1 = (F1_1 + F1_2 + F1_3) / 3;

        cm.Title = ['F1 = ', num2str(F1)];

        % Highlight ON condition in red
        if j == 2
            cm.FontColor = 'red';
        end


        %% --- Load feature importance (frequency contributions)

        if j == 1
            gf = readtable([Path, num2str(new_ID(i)), filesep, ...
                'classifier_OFF', filesep, 'good_features.txt']);
            F1_OFF(i) = F1;
        else
            gf = readtable([Path, num2str(new_ID(i)), filesep, ...
                'classifier_ON', filesep, 'good_features.txt']);
            F1_ON(i) = F1;
        end


        %% --- Separate LEFT and RIGHT hemispheres

        if size(gf,2) == 6
            % Format version 1
            gf_R = gf(string(gf.Var4) == "RIGHT", :);
            gf_L = gf(string(gf.Var4) == "LEFT",  :);

            gf_L = sortrows(gf_L, 5);   % sort by frequency
            gf_R = sortrows(gf_R, 5);
        else
            % Format version 2 (fallback)
            gf_R = gf(string(gf.Var2) == "RIGHT", :);
            gf_L = gf(string(gf.Var2) == "LEFT",  :);

            gf_L = sortrows(gf_L, 3);
            gf_R = sortrows(gf_R, 3);

            % Align column indexing
            gf_R(:,5) = gf_R(:,3);
            gf_L(:,5) = gf_L(:,3);
        end


        %% --- Plot feature importance (frequency vs importance)

        % LEFT hemisphere
        if j == 1
            ax(1) = subplot(232);
            stairs(gf_L.Var5, gf_L.Var1, 'k', 'LineWidth', 2);
            title('Left Hem (OFF)')
        else
            ax(2) = subplot(235);
            stairs(gf_L.Var5, gf_L.Var1, 'r', 'LineWidth', 2);
            title('Left Hem (ON)', 'Color', 'r')
        end
        ylabel('Importance (%)')
        xlabel('Frequency (Hz)')
        xticks([10 15 20 30 40 50 60 70 80 90 100])
        grid minor


        % RIGHT hemisphere
        if j == 1
            ax(3) = subplot(233);
            stairs(gf_R.Var5, gf_R.Var1, 'k', 'LineWidth', 2);
            title('Right Hem (OFF)')
        else
            ax(4) = subplot(236);
            stairs(gf_R.Var5, gf_R.Var1, 'r', 'LineWidth', 2);
            title('Right Hem (ON)', 'Color', 'r')
        end
        ylabel('Importance (%)')
        xlabel('Frequency (Hz)')
        xticks([10 15 20 30 40 50 60 70 80 90 100])
        grid minor

    end

    %% --- Final figure formatting
    sgtitle(name)
    linkaxes(ax, 'y')   % synchronize y-axis across plots

    pause(1)
end