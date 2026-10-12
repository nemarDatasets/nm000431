%% ========================================================================
% Compare decoder performance across therapeutic conditions (group level)
% -------------------------------------------------------------------------
% This script evaluates how decoder performance (wF1 score) depends on:
%   - Training condition: OFF, ON (DBS), or combined (OFF+ON)
%   - Testing condition: OFF vs ON
%
% For each participant:
%   - Load precomputed weighted F1 scores (wF1)
%   - Aggregate results across training/testing combinations
%
% Group-level analysis:
%   - Visualize distributions (boxplots + individual trajectories)
%   - Perform repeated-measures ANOVA (within-subject factor: Training)
%   - Conduct Bonferroni-corrected post-hoc comparisons
%   - Compute effect size (partial eta-squared)
%
% Key question:
%   How robust are decoders when applied across different therapeutic states?
%
% --> Fig. 3e
% ========================================================================
clc

%% --- Initial setup
Path = ['DATA', filesep, 'PD'];

% Participant IDs
new_ID = [1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 21];


%% ========================================================================
% Load decoder performance (wF1 scores)
% ========================================================================
for i = 1:length(new_ID)

    % Load all training/testing combinations
    F1_OFF     = load([Path,num2str(new_ID(i)),filesep,'wF1_OFF.mat']);        % train OFF → test OFF
    F1_ON      = load([Path,num2str(new_ID(i)),filesep,'wF1_ON.mat']);         % train ON → test ON
    F1_OFF_ON  = load([Path,num2str(new_ID(i)),filesep,'wF1_OFF-ON.mat']);     % train OFF → test ON
    F1_ON_OFF  = load([Path,num2str(new_ID(i)),filesep,'wF1_ON-OFF.mat']);     % train ON → test OFF
    F1_Mix_ON  = load([Path,num2str(new_ID(i)),filesep,'wF1_ON+OFF.mat']);     % train MIX → test ON
    F1_Mix_OFF = load([Path,num2str(new_ID(i)),filesep,'wF1_ON+OFF OFF.mat']); % train MIX → test OFF

    % Store results by TEST condition
    % --- Tested OFF
    OFF_OFF(i) = F1_OFF.wF1;      % matched (OFF→OFF)
    ON_OFF(i)  = F1_ON_OFF.wF1;   % mismatch (ON→OFF)
    Mix_OFF(i) = F1_Mix_OFF.wF1;  % mixed training → OFF

    % --- Tested ON
    OFF_ON(i) = F1_OFF_ON.wF1;    % mismatch (OFF→ON)
    ON_ON(i)  = F1_ON.wF1;        % matched (ON→ON)
    Mix_ON(i) = F1_Mix_ON.wF1;    % mixed training → ON
end


%% ========================================================================
% Visualization: boxplots + paired trajectories
% ========================================================================
figure(1)

% Group labels for boxplot (3 training conditions)
G = [ones(1,i), 2*ones(1,i), 3*ones(1,i)];


%% --- TESTED OFF condition
subplot(121)
boxplot([OFF_OFF ON_OFF Mix_OFF], G, ...
    'Labels', {'OFF','ON','Mix'}, 'Symbol','', 'Notch','off')

ylim([0 1])
title('wF1 score (tested OFF)')
ylabel('(%)')
xlabel('Training data')

% Chance level (3 classes → ~0.33)
yline(0.33, '--k')

% Visual separation between groups
xline([1.5 2.5], '--k')

% Overlay individual participant trajectories
for i = 1:length(new_ID)
    hold on
    scatter([1 2 3], [OFF_OFF(i) ON_OFF(i) Mix_OFF(i)], ...
        'filled','MarkerFaceColor','k')
    plot([1 2], [OFF_OFF(i) ON_OFF(i)], 'k', 'LineWidth',0.25)
    plot([2 3], [ON_OFF(i) Mix_OFF(i)], 'k', 'LineWidth',0.25)
end


%% --- TESTED ON condition
subplot(122)
boxplot([OFF_ON ON_ON Mix_ON], G, ...
    'Labels', {'OFF','ON','Mix'}, 'Symbol','', 'Notch','off')

ylim([0 1])
title('wF1 score (tested ON)')
ylabel('(%)')
xlabel('Training data')

yline(0.33, '--k')
xline([1.5 2.5], '--k')

for i = 1:length(new_ID)
    hold on
    scatter([1 2 3], [OFF_ON(i) ON_ON(i) Mix_ON(i)], ...
        'filled','MarkerFaceColor','k')
    plot([1 2], [OFF_ON(i) ON_ON(i)], 'k', 'LineWidth',0.25)
    plot([2 3], [ON_ON(i) Mix_ON(i)], 'k', 'LineWidth',0.25)
end


%% ========================================================================
% Statistical analysis: repeated-measures ANOVA
% ========================================================================

% Within-subject factor: training condition
decoderNames = {'OFF','ON','Mix'};
within = table(categorical(decoderNames(:)), 'VariableNames', {'Training'});

% Create tables (subjects × conditions)
T_OFF = table(OFF_OFF', ON_OFF', Mix_OFF', 'VariableNames', decoderNames);
T_ON  = table(OFF_ON',  ON_ON',  Mix_ON',  'VariableNames', decoderNames);


%% --- ANOVA: TESTED OFF
rm_OFF = fitrm(T_OFF, 'OFF-Mix ~ 1', 'WithinDesign', within);
anova_OFF = ranova(rm_OFF, 'WithinModel', 'Training');

% Post-hoc (Bonferroni corrected)
posthoc_OFF = multcompare(rm_OFF, 'Training', 'ComparisonType','bonferroni');

% Effect size (partial eta-squared)
SS_eff_OFF = anova_OFF.SumSq(1);
SS_err_OFF = anova_OFF.SumSq(2);
pEta2_OFF  = SS_eff_OFF / (SS_eff_OFF + SS_err_OFF);


%% --- ANOVA: TESTED ON
rm_ON = fitrm(T_ON, 'OFF-Mix ~ 1', 'WithinDesign', within);
anova_ON = ranova(rm_ON, 'WithinModel', 'Training');

posthoc_ON = multcompare(rm_ON, 'Training', 'ComparisonType','bonferroni');

SS_eff_ON = anova_ON.SumSq(1);
SS_err_ON = anova_ON.SumSq(2);
pEta2_ON  = SS_eff_ON / (SS_eff_ON + SS_err_ON);


%% ========================================================================
% Display results
% ========================================================================
disp('OFF-test condition');
disp(anova_OFF);
disp(['partial eta^2 = ', num2str(pEta2_OFF)]);
disp(posthoc_OFF);

disp('ON-test condition');
disp(anova_ON);
disp(['partial eta^2 = ', num2str(pEta2_ON)]);
disp(posthoc_ON);

%% --- Print main statistical results (manuscript-style)
fprintf('\n=== SUMMARY STATISTICS ===\n');

%% --- OFF test condition
row = 3; % (Intercept):Training

F_OFF   = anova_OFF.F(row);
p_OFF   = anova_OFF.pValue(row);
df1_OFF = anova_OFF.DF(row);
df2_OFF = anova_OFF.DF(row+1); % denominator df from Error(Training)

% --- Format values (match manuscript style)
p_OFF_str   = sprintf('%.1e', p_OFF);     % e.g., 5.1e-09
p_OFF_str   = strrep(p_OFF_str,'e-0',' × 10⁻'); % nicer formatting (optional)
eta_OFF     = round(pEta2_OFF, 2);        % 0.97

fprintf('\nTested OFF:\n');
fprintf('RM-ANOVA: F(%d, %d) = %.2f, p = %.1e, partial eta^2 = %.2f\n', ...
    df1_OFF, df2_OFF, F_OFF, p_OFF, eta_OFF);


%% --- ON test condition
row = 3;

F_ON   = anova_ON.F(row);
p_ON   = anova_ON.pValue(row);
df1_ON = anova_ON.DF(row);
df2_ON = anova_ON.DF(row+1);

% --- Format values
eta_ON = round(pEta2_ON, 2);   % 0.96

fprintf('\nTested ON:\n');
fprintf('RM-ANOVA: F(%d, %d) = %.2f, p = %.1e, partial eta^2 = %.2f\n', ...
    df1_ON, df2_ON, F_ON, p_ON, eta_ON);