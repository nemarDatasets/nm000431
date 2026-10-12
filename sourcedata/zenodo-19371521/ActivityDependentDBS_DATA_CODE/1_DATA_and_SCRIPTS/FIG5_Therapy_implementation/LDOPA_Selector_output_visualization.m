%% ========================================================================
% Pseudo-online L-DOPA decoder output visualization
% -------------------------------------------------------------------------
% This script visualizes the performance of the L-DOPA classifier by:
%   1) Plotting pseudo-online class probabilities over time
%   2) Extracting and displaying the confusion matrix from cross-validation
%   3) Computing the F1-score from the confusion matrix
%
% This illustrates how well the classifier tracks medication state
% (OFF MED vs MED) in a pseudo-online setting.
%
% % --> Fig. 5c
% ========================================================================

clc; clear; close all

%% --- Define data path and participant
Path   = ['DATA', filesep, 'P'];
new_ID = [3];   % Participant ID (P3)

%% --- Load pseudo-online probabilities
% probs       → Nx2 matrix of class probabilities
% prob_times  → corresponding timestamps
load([Path, num2str(new_ID), filesep, ...
      'Selector LDOPA', filesep, 'online_probs', filesep, ...
      'recordTestSet_S2.mat']);

%% --- Load cross-validation results (text file)
textData = fileread([Path, num2str(new_ID), filesep, ...
    'Selector LDOPA', filesep, 'classifier', filesep, 'cv_result.txt']);

%% ========================================================================
% Extract confusion matrix from text output
% ========================================================================

% Locate confusion matrix section
startIdx = strfind(textData, 'Confusion Matrix');

% Extract relevant block
confMatStr = extractBetween(textData, startIdx, size(textData,2));

% Split into lines
lines = split(confMatStr{1}, newline);

% Keep only lines containing numeric values and class labels
dataLines = lines(contains(lines, {'0.',' OFF MED',' MED'}) & ...
                 cellfun(@(c) any(isstrprop(c, 'digit')), lines));

% Parse numeric values into matrix
confusionMatrix = [];
for k = 1:length(dataLines)-2   % ignore trailing lines
    nums = regexp(dataLines{k}, '\d\.\d+', 'match');
    confusionMatrix = [confusionMatrix; str2double(nums)];
end

% Class labels
classNames = {'OFF MED','MED'};


%% ========================================================================
% Plot results
% ========================================================================

figure
set(gcf,'position',[584   404   510   511])

%% --- (Bottom) Pseudo-online probabilities over time
subplot(2,2,[3 4])

plot(prob_times, probs(:,1), 'Color','r'); hold on
plot(prob_times, probs(:,2), 'Color',[0.537 0.443 0.690])

ylim([0 1])
ylabel('Probability')
title('L-DOPA selector (pseudo-online)')
legend('OFF MED','MED')


%% --- (Top-left) Confusion matrix (cross-validation)
subplot(2,2,1)

cm = confusionchart(round(confusionMatrix*100), classNames);

% Formatting
cm.DiagonalColor    = 'k';
cm.OffDiagonalColor = 'k';

% Normalize by row (recall)
cm.Normalization = 'row-normalized';
CM = cm.NormalizedValues;


%% ========================================================================
% Compute F1-score from confusion matrix
% ========================================================================

% Class 1 (OFF MED)
Recall    = CM(1,1) / sum(CM(1,:));
Precision = CM(1,1) / sum(CM(:,1));
F1_1      = 2 * Recall * Precision / (Recall + Precision);

% Class 2 (MED)
Recall    = CM(2,2) / sum(CM(2,:));
Precision = CM(2,2) / sum(CM(:,2));
F1_2      = 2 * Recall * Precision / (Recall + Precision);

% Mean F1-score
F1 = (F1_1 + F1_2) / 2;

% Display in title
cm.Title = ['Cross-validation F1 = ', num2str(F1, '%.2f')];