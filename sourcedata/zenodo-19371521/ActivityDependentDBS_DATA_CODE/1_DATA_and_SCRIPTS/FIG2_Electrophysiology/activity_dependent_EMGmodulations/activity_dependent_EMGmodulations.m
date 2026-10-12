%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%                      EMGs ACROSS STATES (TABLE VERSION)
% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear all; clc; warning off; close all;


%% -------------------------------------------------------------------------
% Storage: [Patient_ID, SIT, STAND, WALK]
% -------------------------------------------------------------------------
ALL_PATS_EMGs_perSTATE = table();


%% -------------------------------------------------------------------------
% Get list of .mat files in folder
% -------------------------------------------------------------------------
files = dir(['DATA',filesep,'*.mat']);

% -------------------------------------------------------------------------
% Loop over patients
% -------------------------------------------------------------------------
for i = 1:length(files)
    
    % Full file path
    fname = fullfile(files(i).folder, files(i).name);
    S = split(files(i).name,'_'); pat_str = { strtrim( S{end}(1:end-4) ) };
    
    % Display which file is being processed
    fprintf('Processing: %s\n', files(i).name);
    
    % Load file
    this_data = load(fname);

    % Assuming variable inside is called EMG_AUC_perActivity
    T = this_data.EMG_envelopeAUC_perActivity;

    % ---------------------------------------------------------------------
    % Compute mean per activity
    % ---------------------------------------------------------------------
    sit_vals   = T.EMG_envelope_AUC(T.ActivityLabel == "Sit");
    stand_vals = T.EMG_envelope_AUC(T.ActivityLabel == "Stand");
    walk_vals  = T.EMG_envelope_AUC(T.ActivityLabel == "Walk");

    this_mean = [ ...
        mean(sit_vals), ...
        mean(stand_vals), ...
        mean(walk_vals) ];

    % Create one-row table
    T_row = table( ...
        pat_str, ...
        mean(sit_vals), ...
        mean(stand_vals), ...
        mean(walk_vals), ...
        'VariableNames', {'Patient','Sit','Stand','Walk'} );

    % Append
    ALL_PATS_EMGs_perSTATE = [ALL_PATS_EMGs_perSTATE; T_row];

end



%% -------------------------------------------------------------------------
% Plot
% -------------------------------------------------------------------------
figure; hold on;

% Extract numeric matrix for boxplot
data_mat = [ALL_PATS_EMGs_perSTATE.Sit, ALL_PATS_EMGs_perSTATE.Stand, ALL_PATS_EMGs_perSTATE.Walk];

% Boxplot
boxplot(data_mat); hold on;

% Overlay individual points
plot(1, ALL_PATS_EMGs_perSTATE.Sit,   'ko')
plot(2, ALL_PATS_EMGs_perSTATE.Stand, 'ko')
plot(3, ALL_PATS_EMGs_perSTATE.Walk,  'ko')

% Connect within-patient trajectories
for iu = 1:height(ALL_PATS_EMGs_perSTATE)
    plot([1 2 3], data_mat(iu,:), 'k-')
end

% Labels
title(['N pats = ', num2str(height(ALL_PATS_EMGs_perSTATE))],'FontSize',16)
xticklabels({'Sit','Stand','Walk'})
ylabel('EMG envelope AUC')


%% -------------------------------------------------------------------------
% ANOVA
% -------------------------------------------------------------------------
% Run ANOVA
[p,tbl,st] = anova1(data_mat); 

% Extract metrics
F    = tbl{2,5};
df1  = tbl{2,3};
df2  = tbl{3,3};
pval = tbl{2,6};

SSb = tbl{2,2};
SSt = tbl{4,2};
eta2 = SSb / SSt;

% -------------------------------------------------------------------------
% Display results cleanly
% -------------------------------------------------------------------------
fprintf('\nANOVA results:\n');
fprintf('F(%d, %d) = %.3f\n', df1, df2, F);
fprintf('p = %.4g\n', pval);
fprintf('eta^2 = %.3f\n\n', eta2);


%
%-------------------------------------------------------------------------
% Post-hoc comparisons (Bonferroni)
% -------------------------------------------------------------------------
[c,m,h,nms] = multcompare(st, ...
    'display','on', ...
    'alpha',0.01, ...
    'CriticalValueType',"bonferroni");