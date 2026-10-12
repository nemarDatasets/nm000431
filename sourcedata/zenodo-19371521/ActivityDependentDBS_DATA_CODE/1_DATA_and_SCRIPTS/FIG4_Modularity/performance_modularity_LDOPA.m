%% ========================================================================
% Evaluate L-DOPA selector and decoder performance
% -------------------------------------------------------------------------
% This script evaluates:
%
% 1) L-DOPA selector performance:
%    - Ability to distinguish medication state (OFF vs ON L-DOPA)
%    - Across different time points after intake (15, 30, 45 min)
%
% 2) Decoder performance across medication states:
%    - Decoder trained in DBS-only condition (OFF medication)
%    - Decoder trained in DBS + L-DOPA condition (ON medication)
%    - Combined (modular) approach
%
% Outputs:
%   - Probability distributions of L-DOPA state classification
%   - wF1 performance across decoding strategies
%   - Group-level statistics (RM-ANOVA + post-hoc tests)
%
% Key question:
%   Does accounting for medication state improve decoding performance?
%
% --> Fig. 4e
% ========================================================================


clc; clear; close all

%% --- Define data path and cohort
Path = ['DATA', filesep, 'PD'];
new_ID = [1,3,4,5,6,7,9,10,21];


%% ========================================================================
% 1) L-DOPA SELECTOR PERFORMANCE
% ========================================================================
for i = 1:length(new_ID)

    % --- Load selector probabilities at different medication stages
    m_DBS = load([Path,num2str(new_ID(i)),filesep,'Selector LDOPA',filesep,'median_probs_DBS.mat']); % OFF medication (DBS only)
    m_15  = load([Path,num2str(new_ID(i)),filesep,'Selector LDOPA',filesep,'median_probs_m_15.mat']); % +15 min
    m_30  = load([Path,num2str(new_ID(i)),filesep,'Selector LDOPA',filesep,'median_probs_m_30.mat']); % +30 min
    m_45  = load([Path,num2str(new_ID(i)),filesep,'Selector LDOPA',filesep,'median_probs_m_45.mat']); % +45 min

    % --- Store probabilities [P(OFF), P(ON)]
    M_DBS(i,:) = m_DBS.median_probs_DBS;
    M_15(i,:)  = m_15.median_probs_m_15;
    M_30(i,:)  = m_30.median_probs_m_30;
    M_45(i,:)  = m_45.median_probs_m_45;
end


%% --- Plot selector probabilities across medication states
figure

G = [ones(1,length(new_ID)) 2*ones(1,length(new_ID))];

% OFF medication (baseline)
subplot(141)
boxplot(M_DBS, G, 'Whisker',2, ...
    'Labels', {'OFF MED','ON MED'}, 'Symbol','', 'Notch','off')
ylim([0 1])
yline(0.5, '--k')   % chance level
ylabel('Probability')
title('MED OFF')
hold on
scatter([1 2], M_DBS, 'filled', 'MarkerFaceColor','k')

% +15 min
subplot(142)
boxplot(M_15, G, 'Whisker',2, ...
    'Labels', {'OFF MED','ON MED'}, 'Symbol','', 'Notch','off')
ylim([0 1])
yline(0.5, '--k')
title('MED +15 min')
hold on
scatter([1 2], M_15, 'filled', 'MarkerFaceColor','k')

% +30 min
subplot(143)
boxplot(M_30, G, 'Whisker',2, ...
    'Labels', {'OFF MED','ON MED'}, 'Symbol','', 'Notch','off')
ylim([0 1])
yline(0.5, '--k')
title('MED +30 min')
hold on
scatter([1 2], M_30, 'filled', 'MarkerFaceColor','k')

% +45 min
subplot(144)
boxplot(M_45, G, 'Whisker',2, ...
    'Labels', {'OFF MED','ON MED'}, 'Symbol','', 'Notch','off')
ylim([0 1])
yline(0.5, '--k')
title('MED +45 min')
hold on
scatter([1 2], M_45, 'filled', 'MarkerFaceColor','k')

%% ========================================================================
% WILCOXON SIGNED-RANK TEST (OFF MED vs ON MED)
% ========================================================================

fprintf('\n=== WILCOXON SIGNED-RANK TESTS ===\n');

condNames = {'DBS only','L-DOPA +15 min','L-DOPA +30 min','L-DOPA +45 min'};
allData = {M_DBS, M_15, M_30, M_45};

for i = 1:length(allData)

    data = allData{i};

    % Column 1 = OFF MED probability
    % Column 2 = ON MED probability
    x = data(:,1);
    y = data(:,2);

    % Remove NaNs (important!)
    valid = ~isnan(x) & ~isnan(y);
    x = x(valid);
    y = y(valid);

    % Wilcoxon signed-rank test
    [p,~,stats] = signrank(x, y);

    % MATLAB returns signed rank sum → convert to W (as reported)
    W = stats.signedrank;

    fprintf('%s: W = %d, p = %.4f\n', condNames{i}, W, p);
end


%% ========================================================================
% 2) DECODER PERFORMANCE ACROSS MEDICATION STATES
% ========================================================================
clc; clearvars -except Path new_ID

for i = 1:length(new_ID)

    % --- Load decoder performance (wF1 scores)
    F1_DBS     = load([Path,num2str(new_ID(i)),filesep,'Selector LDOPA',filesep,'wF1_DBS.mat']);     % trained/tested OFF medication
    F1_ON      = load([Path,num2str(new_ID(i)),filesep,'wF1_ON.mat']);                                % trained/tested ON medication
    F1_DBS_ON  = load([Path,num2str(new_ID(i)),filesep,'Selector LDOPA',filesep,'wF1_DBS-ON.mat']);  % train OFF → test ON
    F1_ON_DBS  = load([Path,num2str(new_ID(i)),filesep,'Selector LDOPA',filesep,'wF1_ON-DBS.mat']);  % train ON → test OFF

    % --- Aggregate performance
    DBS(i)   = (F1_DBS.wF1 + F1_DBS_ON.wF1) / 2;   % OFF-trained decoder
    ON(i)    = (F1_ON.wF1  + F1_ON_DBS.wF1) / 2;   % ON-trained decoder
    COMBO(i) = (F1_DBS.wF1 + F1_ON.wF1) / 2;       % modular / combined
end


%% --- Plot decoder performance
figure

G = [ones(1,length(DBS)) 2*ones(1,length(DBS)) 3*ones(1,length(DBS))];

boxplot([DBS ON COMBO], G, ...
    'Whisker',2, ...
    'Labels', {'OFF','ON','Modular'}, ...
    'Symbol','', 'Notch','off'); hold on

ylim([0 1])
title('Decoder performance across medication states')

yline(0.33, '--k')   % chance level (3 classes)
ylabel('wF1')
xlabel('Decoder type')
xline([1.5 2.5], '--k')

% Overlay individual trajectories
for i = 1:length(DBS)
    scatter([1 2 3], [DBS(i) ON(i) COMBO(i)], ...
        'filled', 'MarkerFaceColor','k')
    plot([1 2], [DBS(i) ON(i)], 'k', 'LineWidth',0.25)
    plot([2 3], [ON(i) COMBO(i)], 'k', 'LineWidth',0.25)
end


%% ========================================================================
% 3) STATISTICS: repeated-measures ANOVA
% ========================================================================

decoderNames = {'OFF','ON','Modular'};
within = table(categorical(decoderNames(:)), 'VariableNames', {'Training'});

T = table(DBS', ON', COMBO', 'VariableNames', decoderNames);

rm = fitrm(T, 'OFF-Modular ~ 1', 'WithinDesign', within);
anova = ranova(rm, 'WithinModel', 'Training');
posthoc = multcompare(rm, 'Training', 'ComparisonType', 'bonferroni');


%% --- Extract correct ANOVA row (main effect)

idx = strcmp(anova.Properties.RowNames, '(Intercept):Training');

F    = anova.F(idx);
p    = anova.pValue(idx);
df1  = anova.DF(idx);

idx_err = strcmp(anova.Properties.RowNames, 'Error(Training)');
df2  = anova.DF(idx_err);

% Effect size
SS_eff = anova.SumSq(idx);
SS_err = anova.SumSq(idx_err);
pEta2  = SS_eff / (SS_eff + SS_err);


%% --- Display results (manuscript-ready)

fprintf('\n=== L-DOPA DECODER STATISTICS ===\n');
fprintf('RM-ANOVA: F(%d, %d) = %.2f, p = %.2e, partial eta^2 = %.2f\n', ...
    df1, df2, F, p, pEta2);

disp(posthoc)


%% --- SUMMARY STATISTICS (manuscript-ready)

fprintf('\n=== SUMMARY STATISTICS (L-DOPA DECODERS) ===\n');

% Extract main effect (Training)
idx = strcmp(anova.Properties.RowNames, '(Intercept):Training');

F    = anova.F(idx);
p    = anova.pValue(idx);
df1  = anova.DF(idx);

% Extract error term for correct df2
idx_err = strcmp(anova.Properties.RowNames, 'Error(Training)');
df2  = anova.DF(idx_err);

fprintf('\nDecoder comparison across medication states:\n');
fprintf('RM-ANOVA: F(%d, %d) = %.2f, p = %.2e, partial eta^2 = %.3f\n', ...
    df1, df2, F, p, pEta2);
