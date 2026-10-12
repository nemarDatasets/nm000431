% Therapy-specific spectral features visualization of 
% Locomotor Activity Decoder

%% Participant folder should be structured as such
%      PARTICIPANT_FOLDER/                                           
%       ├── ON/                                         
%       │   └── fif/
%       │       ├── dataFile_*.fif                      
%       │       ├── classifier_L/
%       │       │   ├── classifier-64bit.pkl
%       │       │   ├── cv_result.txt
%       │       │   └── good_features.txt
%       │       └── classifier_R/
%       │           ├── classifier-64bit.pkl
%       │           ├── cv_result.txt
%       │           └── good_features.txt
%       └── OFF/                                        
%            └── fif/
%               ├── dataFile_*.fif                      
%               ├── classifier_L/
%               │   ├── classifier-64bit.pkl
%               │   ├── cv_result.txt
%               │   └── good_features.txt
%               └── classifier_R/
%                   ├── classifier-64bit.pkl
%                   ├── cv_result.txt
%                   └── good_features.txt
%%

clc; clear; close all;
addpath(genpath("./Functions"))

%% Inizialization
% CHANGE WITH YOUR DATA PATH
basePath = 'YOUR-DATA-PATH';

% TO CHANGE ACCORDING TO PARTICIPANT
ID = 4;% ID name for the patients
condition = 2; % 0=OFF, 1=ON, 2=BOTH
colors = {'#FA525B','#8971B0'};

subject_id = "P" + num2str(ID);
idPath = fullfile(basePath, subject_id);

path_OFF = fullfile(idPath, "OFF", "fif");
path_ON = fullfile(idPath, "ON", "fif");

%% Visualization
figure;
switch condition
    case 0 % OFF

        plotFeatures(path_OFF, 'good_features', colors{1});
        plotCM(path_OFF, 'cv_result', 245, colors{1}, 'Left Hem');
        plotCM(path_OFF, 'cv_result', 246, colors{1}, 'Right Hem');
        subplot(2,4,[3 4]),legend('MED OFF','MED')
    case 1 % ON

        plotFeatures(path_ON, 'good_features', colors{2});
        plotCM(path_ON, 'cv_result', 247, colors{2}, 'Left Hem');
        plotCM(path_ON, 'cv_result', 248, colors{2}, 'Right Hem');
        subplot(2,4,[3 4]),legend('MED OFF','MED')
    case 2 % BOTH
        plotFeatures(path_OFF, 'good_features', colors{1});
        hold on;
        plotFeatures(path_ON, 'good_features', colors{2});
        subplot(2,4,[3 4]),legend('MED OFF','MED')
        plotCM(path_OFF, 'cv_result', 245, colors{1}, 'Left Hem');
        plotCM(path_OFF, 'cv_result', 246, colors{1}, 'Right Hem');
        plotCM(path_ON, 'cv_result', 247, colors{2}, 'Left Hem');
        plotCM(path_ON, 'cv_result', 248, colors{2}, 'Right Hem');
end
