%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%        ACTIVITY-DEPENDENT LFP MODULATIONS ACROSS PATIENTS
% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%
% This script:
%   - Loads LFP modulation data across patients
%   - Extracts band-specific activity modulation
%   - Normalizes values relative to OFF condition
%   - Plots modulation across 3 behavioral conditions
%   - Separates OFF vs ON therapy
%
% Assumes:
%   TT_ALL_PATS = table with:
%       col 1     → OFF/ON label (1 = OFF, 0 = ON)
%       col 2:end → band-specific values (triplets per band)
%       last cols → patient / hemisphere info

clear; clc; close all;
addpath(['src',filesep]);

%% -------------------------------------------------------------------------
% Load data
% -------------------------------------------------------------------------
% Define patient cohorts, experimental conditions, and corresponding data paths.
% Only ONE block should be active at a time depending on the analysis.
%
% - "Standard_of_care_Therapy": patients assessed under baseline clinical setting
% - "LDOPA": patients assessed across dopaminergic medication states (OFF vs L-DOPA)
% - "DBS": patients assessed across stimulation conditions (OFF vs STN-DBS)
%
% Note: Patient lists differ across datasets due to availability and inclusion criteria.

dataPath = ['DATA',filesep];

% -----------------------------
% 1. Standard of care (baseline cohort)
% -----------------------------
%{
pats = [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,21];
conds    = {'OFF','ON'};
%}
% -----------------------------
% 2. L-DOPA cohort (medication effects)
% -----------------------------
%
pats = [22,24,25,19,26,27,28,29,30,31,32];
conds    = {'OFF','LDOPA'};
%}
% -----------------------------
% 3. STN-DBS cohort (stimulation effects)
% -----------------------------
%{
pats = [1,2,3,4,5,6,7,8,9,10,12,21,22,24,30];
conds    = {'OFF','DBS'};
%}

% Plotting flags 
plot_PSDs   = false; % aperiodic / periodic check 
plot_Powers = false; % band power trajectories

[TT_ALL_PATS, logBands] = createTable_LFP_modulations( ...
    pats, conds, dataPath, plot_PSDs, plot_Powers);

%load 'TT_ALL_PATS.mat'

%% -------------------------------------------------------------------------
% Plot settings
% -------------------------------------------------------------------------
thisFig_num = 1;

%% -------------------------------------------------------------------------
% Loop over frequency bands (groups of 3 columns)
% -------------------------------------------------------------------------
band_names = {'Low beta','High beta','Gamma'};
i_band = 0;

for iy = 2:3:size(TT_ALL_PATS,2)-2
    
    %% ---------------------------------------------------------------------
    % Extract band-specific data
    % ---------------------------------------------------------------------
    i_band = i_band + 1;
    band_label = band_names{i_band};

    fprintf('\nProcessing band: %s\n', band_label);

    this_TT   = TT_ALL_PATS(:, iy:iy+2);
    this_Arr  = table2array(this_TT);

    % Extract metadata
    isOFF   = TT_ALL_PATS{:,1};                     % condition (OFF=1, ON=0)
    patInfo = TT_ALL_PATS{:,end-1:end};             % [hemi, patient]
    
    % Unique hemisphere identifier
    pat_hems = patInfo(:,2)*10 + patInfo(:,1);

    %% ---------------------------------------------------------------------
    % Remove rows with NaNs (ensuring paired conditions remain valid)
    % ---------------------------------------------------------------------
    bad_rows = any(isnan(this_Arr),2);
    
    this_Arr(bad_rows,:) = [];
    isOFF(bad_rows,:)    = [];
    patInfo(bad_rows,:)  = [];

    % Ensure proper OFF/ON pairing
    if any(diff(isOFF)==0)
        idx_problem = find(diff(isOFF)==0)+1;
        this_Arr(idx_problem,:) = [];
        isOFF(idx_problem,:)    = [];
        patInfo(idx_problem,:)  = [];
    end

    %% ---------------------------------------------------------------------
    % Separate conditions
    % ---------------------------------------------------------------------
    idx_OFF = isOFF == 1;
    idx_ON  = isOFF == 0;

    %% ---------------------------------------------------------------------
    % Normalize relative to OFF baseline
    % (using median of first condition column)
    % ---------------------------------------------------------------------
    norm_factor = median(this_Arr(idx_OFF,1));
    this_Arr = this_Arr ./ norm_factor;

    fprintf('*** Number of hemispheres: %d\n', ...
        size(unique([isOFF patInfo],'rows'),1)/2);

    %% ---------------------------------------------------------------------
    % Plot
    % ---------------------------------------------------------------------
    figure(thisFig_num + iy); clf;
    set(gcf,'position',[280 239 866 486],'color','w')

    axs(1) = subplot(1,2,1); hold on;
    plot_condition(this_Arr(idx_OFF,:), patInfo(idx_OFF,:), 'OFF');
    title([band_label ' - OFF THERAPY'],'fontsize',16)

    axs(2) = subplot(1,2,2); hold on;
    plot_condition(this_Arr(idx_ON,:), patInfo(idx_ON,:), 'STANDARD');
    title([band_label ' - STANDARD THERAPY'],'fontsize',16)

    linkaxes(axs,'y');

    %% -------------------------------------------------------------------------
    % Two-way repeated-measures ANOVA (Condition × State)
    % -------------------------------------------------------------------------

    % Ensure equal number of observations (paired design)
    N = min(sum(idx_OFF), sum(idx_ON));

    data_OFF = this_Arr(idx_OFF,:);
    data_ON  = this_Arr(idx_ON,:);

    data_OFF = data_OFF(1:N,:);
    data_ON  = data_ON(1:N,:);

    % Build table: [A1 B1 C1 A2 B2 C2]
    tbl = array2table([data_OFF, data_ON], ...
        'VariableNames', {'A1','B1','C1','A2','B2','C2'});

    % Within-subject design
    within = table( ...
        categorical({'OFF';'OFF';'OFF';'ON';'ON';'ON'}), ...
        categorical({'A';'B';'C';'A';'B';'C'}), ...
        'VariableNames', {'Condition','State'});

    % Fit repeated-measures model
    rm = fitrm(tbl, 'A1-C2 ~ 1', 'WithinDesign', within);

    % Run ANOVA (Condition × State)
    ranovatbl = ranova(rm, 'WithinModel', 'Condition*State');

    disp('--- RM ANOVA RESULTS ---')
    disp(ranovatbl)

    %% -------------------------------------------------------------------------
    % Extract key statistics (GG-corrected)
    % -------------------------------------------------------------------------

    extract_rm_stats(ranovatbl, band_label);

    %% -------------------------------------------------------------------------
    % Post-hoc tests
    % -------------------------------------------------------------------------

    % State within each condition (OFF: A vs B vs C; ON: A vs B vs C)
    mc_state_by_cond = multcompare(rm, 'State', 'By', 'Condition', ...
        'ComparisonType','bonferroni');

    % Condition within each state (OFF vs ON for A, B, C)
    mc_cond_by_state = multcompare(rm, 'Condition', 'By', 'State', ...
        'ComparisonType','bonferroni');

    pause
end



%% =========================================================================
%                          HELPER FUNCTION
% =========================================================================
function plot_condition(data, patInfo, label_str)

    % Plot individual trajectories
    for i = 1:size(data,1)

        % Default color
        col = [0.5 0.5 0.5];

        % Plot trajectory
        plot([1 2 3], data(i,:), 'o-', 'color', col, 'linewidth',1);

    end

    % Boxplot + mean ± SEM
    boxplot(data,'Widths',0.3,'color','k'); hold on;
    mu = mean(data);
    sem = std(data)./sqrt(size(data,1));

    plot([1 2 3], mu, 'ko','markerfacecolor','k')
    errorbar([1 2 3], mu, sem, 'k','linewidth',2)

    % Axes
    set(gca,'xlim',[0.5 3.5], ...
        'xtick',[1 2 3], ...
        'fontsize',14);
    
    if exist('fn_1','var')
        set(gca,'xticklabel',{fn_1,fn_2,fn_3});
    end
    
    xtickangle(45)
    grid on

    title([label_str ' THERAPY'],'fontsize',16)
end




function extract_rm_stats(ranovatbl, band_label)

    % Correct row names in ranova table
    effects = { ...
        '(Intercept):Condition', ...
        '(Intercept):State', ...
        '(Intercept):Condition:State'};

    labels = {'Condition','State','Condition:State'};

    % Choose correct p column
    if ismember('pValueGG', ranovatbl.Properties.VariableNames)
        pcol = 'pValueGG';
    else
        pcol = 'pValue';
    end
    
    fprintf('\n===== %s =====\n', band_label);

    for i = 1:length(effects)
        
        eff = effects{i};
        label = labels{i};

        % Find rows
        idx_eff = find(strcmp(ranovatbl.Properties.RowNames, eff));
        idx_err = find(strcmp(ranovatbl.Properties.RowNames, ['Error(' label ')']));

        % Extract values
        F   = ranovatbl{idx_eff, 'F'};
        df1 = ranovatbl{idx_eff, 'DF'};
        df2 = ranovatbl{idx_err, 'DF'};
        p   = ranovatbl{idx_eff, pcol};

        SS_eff = ranovatbl{idx_eff, 'SumSq'};
        SS_err = ranovatbl{idx_err, 'SumSq'};
        eta2p  = SS_eff / (SS_eff + SS_err);

        % Print
        fprintf('%s: F(%d,%d) = %.2f, p = %.3g, η² = %.2f\n', ...
            label, df1, df2, F, p, eta2p);
    end
end