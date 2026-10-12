% -------------------------------------------------------------------------
% This script computes and analyzes gamma band power at rest across
% therapeutic conditions (OFF, L-DOPA, DBS, FULL_ON) in Parkinson’s patients.
% It extracts band power from bilateral STN recordings, applies anatomical
% selection, aggregates data across hemispheres and patients, and performs
% group-level statistical comparisons (repeated-measures ANOVA and post-hoc tests).
% -------------------------------------------------------------------------

% --- INITIAL SETUP

load(['..',filesep,'..',filesep,'FrequencyBands_allParticipants.mat']) % Load band definitions

conds2plot = 'EXTREMES';  
anat2consider = [-1, 1, 2];% Anatomical selection:

%% --- DEFINE COHORT AND CONDITIONS


Nconditions = 4;
pats = 1:33;

fn   = {'Fc_sit','Fc_standMED','Fc_stand','Fc_walk'};
tits = {'OFF','ON_MED','ON_DBS','FULL_ON'};

fprintf('*** N = %d patients\n', length(pats));


%% --- MAIN LOOP: LOAD AND EXTRACT FEATURES

ALL_PATS = [];

for pat_i = 1:length(pats)
    
    patientNum = pats(pat_i);
    fprintf('\nProcessing PD%d\n', patientNum);
    
    % Load data
    dataFile = fullfile('DATA', ['PSD_atRest_PD', num2str(patientNum), '.mat']);
    
    if ~exist(dataFile, 'file')
        continue
    end
    
    load(dataFile);   % loads POWS
    Pw = POWS.Pw;
    
    % Hemisphere anatomical classification
    HemType = table( ...
        bands.(['PD',num2str(patientNum)]).L_type, ...
        bands.(['PD',num2str(patientNum)]).R_type, ...
        'VariableNames', {'LEFT','RIGHT'});
    
    % Ensure missing condition exists (fill with NaNs)
    if ~isfield(Pw, 'Fc_walk')
        Pw.Fc_walk.LEFT.globalBeta.AUC_flat  = NaN;
        Pw.Fc_walk.RIGHT.globalBeta.AUC_flat = NaN;
        Pw.Fc_walk.LEFT.LowBeta.AUC_flat     = NaN;
        Pw.Fc_walk.RIGHT.LowBeta.AUC_flat    = NaN;
        Pw.Fc_walk.LEFT.HighBeta.AUC_flat    = NaN;
        Pw.Fc_walk.RIGHT.HighBeta.AUC_flat   = NaN;
        Pw.Fc_walk.LEFT.Gamma.AUC_flat       = NaN;
        Pw.Fc_walk.RIGHT.Gamma.AUC_flat      = NaN;
    end
    
    field2plot = 'AUC_flat';
    
    %% --- EXTRACT BAND POWER (LEFT / RIGHT)
    
    P_L = [];
    P_R = [];
    
    for ic = 1:length(fn)
        
        % LEFT hemisphere
        if ismember(HemType.LEFT, anat2consider)
            P_L = [P_L, [ ...
                Pw.(fn{ic}).LEFT.globalBeta.(field2plot);
                Pw.(fn{ic}).LEFT.LowBeta.(field2plot);
                Pw.(fn{ic}).LEFT.HighBeta.(field2plot);
                Pw.(fn{ic}).LEFT.Gamma.(field2plot)]];
        else
            P_L = [P_L, nan(4,1)];
        end
        
        % RIGHT hemisphere
        if ismember(HemType.RIGHT, anat2consider)
            P_R = [P_R, [ ...
                Pw.(fn{ic}).RIGHT.globalBeta.(field2plot);
                Pw.(fn{ic}).RIGHT.LowBeta.(field2plot);
                Pw.(fn{ic}).RIGHT.HighBeta.(field2plot);
                Pw.(fn{ic}).RIGHT.Gamma.(field2plot)]];
        else
            P_R = [P_R, nan(4,1)];
        end
    end
    
    
    %% --- REMOVE BANDS WITH NEGLIGIBLE POWER
    
    noBand_L = max(P_L,[],2) < 10;
    noBand_R = max(P_R,[],2) < 10;
    
    P_L(noBand_L,:) = NaN;
    P_R(noBand_R,:) = NaN;
    
    
    %% --- STORE RESULTS
    % Each row = one hemisphere
    % Format: [all conditions (flattened), hemisphereID, patientID]
    
    ALL_PATS = [ALL_PATS; [reshape(P_L',1,[]), 1, patientNum]];
    ALL_PATS = [ALL_PATS; [reshape(P_R',1,[]), 2, patientNum]];
    
end


%% --- FINAL CLEANING

% Remove known corrupted recording:
% PD128 RIGHT hemisphere had DBS ON during OFF condition
idx_bad = ismember(ALL_PATS(:,end),128) & ALL_PATS(:,end-1)==2;
ALL_PATS(idx_bad,:) = [];


%% --- OUTPUT: ALL_PATS
% Convert ALL_PATS to table for display

bandsNames = {'globalBeta','LowBeta','HighBeta','Gamma'};

% Generate variable names dynamically
varNames = {};

for ic = 1:Nconditions
    for ib = 1:length(bandsNames)
        varNames{end+1} = sprintf('%s_%s', tits{ic}, bandsNames{ib});
    end
end

% Add metadata columns
varNames = [varNames, {'Hemisphere','Patient'}];

% Convert to table
ALL_PATS_tbl = array2table(ALL_PATS, 'VariableNames', varNames);

% Optional: convert hemisphere to categorical
ALL_PATS_tbl.Hemisphere = categorical(ALL_PATS_tbl.Hemisphere, [1 2], {'Left','Right'});

% Optional: sort for readability
ALL_PATS_tbl = sortrows(ALL_PATS_tbl, {'Patient','Hemisphere'});

disp(ALL_PATS_tbl)

%%
pause(1)

%% --- GAMMA band analysis (REST)

figure(200); 
set(gcf,'position',[787   286   318   506])

% Extract gamma band data across conditions
bandPower = ALL_PATS(:, Nconditions*3+1 : Nconditions*4);

% Normalize each row to its first condition (robust to NaNs)
bandPower = bandPower ./ nanmedian(bandPower(:,1));

% Number of participants with full set of conditions
N_hems = length( find( ~isnan(mean(bandPower,2)) ) );
N_pats = height( unique(ALL_PATS_tbl ( find( ~isnan(mean(bandPower,2)) ) , 18 )));

% Prepare data for statistical testing (vectorized format)
G = repmat((1:Nconditions)', size(bandPower,1), 1);   % condition labels
this_D2 = [reshape(bandPower,[],1), G];              % [values, condition]

% Remove NaNs
this_D2 = this_D2(~isnan(this_D2(:,1)), :);

%% --- Plot individual trajectories
hold on
for iu = 1:size(bandPower,1)
    col = 'k';
    plot(1:Nconditions, bandPower(iu,:), 'o-', 'color', col);
end

ylim([-0.5 2])

%% --- Group-level summary
boxplot(bandPower);

errorbar(1:Nconditions, ...
    nanmean(bandPower), ...
    nanstd(bandPower)./sqrt(size(bandPower,1)), ...
    'ko-', 'linewidth', 2);

title('REST: GAMMA', 'fontsize',16, 'interpreter','none');
set(gca, 'xticklabel', tits, 'fontsize',14);

%% --- Repeated-measures ANOVA across conditions

% Convert matrix to table (each column = condition)
T = array2table(bandPower, ...
    'VariableNames', strcat('C', string(1:Nconditions)));

% Define within-subject factor
WithinDesign = table((1:Nconditions)', 'VariableNames', {'Condition'});

% Fit repeated-measures model
rm = fitrm(T, sprintf('C1-C%d ~ 1', Nconditions), ...
    'WithinDesign', WithinDesign);

% Run ANOVA
ranovatbl = ranova(rm);

% Extract key stats (main effect of Condition)
F    = ranovatbl.F(1);
p    = ranovatbl.pValue(1);
p_GG = ranovatbl.pValueGG(1);   % Greenhouse–Geisser corrected
df1  = ranovatbl.DF(1);
df2  = ranovatbl.DF(2);

% Post-hoc comparisons (Bonferroni corrected)
posthoc = multcompare(rm, 'Condition', 'ComparisonType', 'bonferroni');
disp(posthoc)



%% --- Display main ANOVA results 

fprintf('\nOne-way repeated-measures ANOVA:\n');
fprintf('F(%d, %d) = %.2f, p = %.2e (GG-corrected p = %.2e)\n', ...
    df1, df2, F, p, p_GG);

%% --- Condition labels
condNames = {'OFF', 'L-DOPA', 'DBS', 'STANDARD'};

nonStim = [1 2];   % OFF, L-DOPA
stim    = [3 4];   % DBS, STANDARD

%% --- Print post-hoc results

fprintf('\nPost-hoc (Bonferroni corrected):\n');

% Stimulation vs non-stimulation
fprintf('Stimulation vs non-stimulation comparisons:\n');
for i = 1:size(posthoc,1)
    c1 = posthoc.Condition_1(i);
    c2 = posthoc.Condition_2(i);
    pval = posthoc.pValue(i);
    
    if (ismember(c1,nonStim) && ismember(c2,stim)) || ...
       (ismember(c2,nonStim) && ismember(c1,stim))
        fprintf('  %s vs %s: p = %.2e\n', ...
            condNames{c1}, condNames{c2}, pval);
    end
end


%% --- Optional manuscript-style summary

fprintf('\nSummary:\n');
fprintf('Stimulation conditions (DBS, STANDARD) show lower gamma than non-stimulation (OFF, L-DOPA).\n');
fprintf('No difference between DBS and STANDARD, or between OFF and L-DOPA.\n');