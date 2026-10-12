%% Decoder of L-DOPA states output Visualization

% Cross Validation + pseudo-online probabilities of 
% the L-DOPA Selector

clc, clear, close all
%% Initizialization
Path='YOUR-DATA-PATH';
ID = 3; 
subject = "P" + num2str(ID);

%% Load path
probs_file = fullfile(Path, subject, "fif",  "online_probs", "recordTestSet.mat");
cv_file = fullfile(Path, subject, "fif", "classifier", "cv_result.txt");


load(probs_file); % load psudo online probabilities from decoder output
textData=fileread(cv_file); % load Cross-validation results from decoder output

startIdx = strfind(textData, 'Confusion Matrix');
confMatStr = extractBetween(textData, startIdx, size(textData,2)); 
lines = split(confMatStr{1}, newline);
dataLines = lines(contains(lines, {'0.',' OFF MED',' MED'}) & cellfun(@(c) any(isstrprop(c, 'digit')), lines));
  
%% Confusion matrix computation
confusionMatrix = [];
for k = 1:length(dataLines)-2
    nums = regexp(dataLines{k}, '\d\.\d+', 'match');
    nums = str2double(nums);
    confusionMatrix = [confusionMatrix; nums];
end   
classNames={'OFF MED','MED'};  

%% Visualization
figure
subplot(2,2,[3 4])
plot(prob_times,probs(:,1),Color='r'),hold on
plot(prob_times,probs(:,2),Color=[0.537 0.443 0.690])
ylim([0 1]),ylabel('Probabilities'),title('LDOPA Selector'),legend('OFF MED','MED')

subplot(221)
cm=confusionchart(round(confusionMatrix*100),classNames);
cm.DiagonalColor='k';
cm.OffDiagonalColor='k';
CM=cm.NormalizedValues;
cm.Normalization='row-normalized';

Recall=CM(1,1)/sum(CM(1,:));
Precision=CM(1,1)/sum(CM(:,1));
F1_1=2*Recall*Precision/(Recall+Precision);
Recall=CM(2,2)/sum(CM(2,:));
Precision=CM(2,2)/sum(CM(:,2));
F1_2=2*Recall*Precision/(Recall+Precision);

F1=(F1_1+F1_2)/2;
cm.Title = ['CrossVal  F1 =',num2str(F1)];