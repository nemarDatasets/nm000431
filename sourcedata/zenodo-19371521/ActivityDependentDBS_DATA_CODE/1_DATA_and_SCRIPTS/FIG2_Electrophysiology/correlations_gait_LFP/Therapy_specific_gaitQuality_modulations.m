%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   CORRELATION BETWEEN GAIT (STEP LENGTH) AND LFP POWER (WALK STATE)
%
%   For each patient:
%   - Extract gait performance (step length)
%   - Extract LFP band power during WALK (LowBeta, HighBeta, Gamma)
%   - Select hemispheres based on anatomical location
%   - Normalize to OFF condition
%   - Store results in structured tables
%
%   Additionally:
%   - Compute gait performance matrix (walking speed)
% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
clear; clc; close all


%% --- PATIENTS (FINAL SELECTION)
pats = [1,3,4,5,6,7,8,9,10];

%% --- PREALLOCATE GAIT MATRIX
ALL_results_m_ALL = nan(length(pats),7);

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%                           LOOP OVER PATIENTS
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

for pat_num = 1:length(pats)

    patientNum = pats(pat_num)

    %% --- LOAD GAIT RESULTS
    load(['DATA',filesep,'GAIT_PD',num2str(patientNum),'.mat']);

    %% --- COLLECT GAIT DATA
    ALL_results = [];
    ALL_results_m = [];
    names = [];

    for cond_num = 1:length(results)

        Nn = length(results(cond_num).speed);

        if (~Nn == 0)

            % Raw step length values
            ALL_results = [ALL_results; ...
                [results(cond_num).step_length cond_num*ones(length(results(cond_num).step_length),1)]];

            % Median step length per condition
            ALL_results_m = [ALL_results_m; ...
                [median(results(cond_num).step_length) cond_num]];

            % Mean speed per condition (for later boxplots)
            ALL_results_m_ALL(pat_num,cond_num) = mean(results(cond_num).speed);

            names = [names; {results(cond_num).condition}];
        end
    end

    %% --- PLOT GAIT DISTRIBUTIONS
    %figure(100); clf;
    %set(gcf,'position',[1477 619 325 457],'color','w');
    %boxplot(ALL_results(:,1),ALL_results(:,2));
    %set(gca,'xticklabel',names);
    %title('step length');

end


%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%                GAIT PERFORMANCE ANALYSIS (WALKING SPEED)
%
% - Boxplot across conditions
% - Individual patient trajectories
% - Non-parametric statistics (Kruskal-Wallis + post-hoc)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

ALL_results_m_ALL = ALL_results_m_ALL ./ ALL_results_m_ALL(:,1);

%% --- PREP PLOTTING
gait_table = array2table(ALL_results_m_ALL, ...
    'VariableNames', {'OFF','Cond1','DBS','post_15mins','post_30mins','post_45mins','Cond6'});


gait_table.Patient = pats(:);
gait_table = movevars(gait_table, 'Patient', 'Before', 1);

disp(gait_table)


%% --- SELECT SUBSET OF CONDITIONS FOR STATS
% Keep columns: 1 (OFF) and 3–6 (selected therapy conditions)
conds2analyse = [1,3:6];
ALL_results_m_ALL = ALL_results_m_ALL(:,conds2analyse);

%% --- PLOT
figure();
set(gcf,'position',[1015         258         417         644])

% --- Boxplot across all conditions (columns = conditions)
boxplot(ALL_results_m_ALL());
hold on

% --- Log scale for multiplicative interpretation
ax = gca;
ax.YAxis.Scale = "log";

% --- Overlay individual patient values
for iu = 1:size(ALL_results_m_ALL,1)
    plot(1:size(ALL_results_m_ALL,2), ALL_results_m_ALL(iu,:), 'o')
end


%% --- NON-PARAMETRIC TEST (KRUSKAL–WALLIS)
dataKW = ALL_results_m_ALL;

[p,t,st] = kruskalwallis(dataKW);

%% --- EXTRACT KRUSKAL–WALLIS STATISTICS
H  = cell2mat(t(2,5));   % Chi-square statistic
df = cell2mat(t(2,3));   % degrees of freedom
N  = sum(~isnan(dataKW(:))); % total number of observations

%% --- ETA-SQUARED (EFFECT SIZE)
eta2 = (H - df) / (N - 1);

%% --- DISPLAY RESULTS
fprintf('Kruskal-Wallis: H(%d) = %.2f, p = %.3e, eta^2 = %.3f\n', df, H, p, eta2);

%% --- POST-HOC MULTIPLE COMPARISONS
[c,m,h,nms] = multcompare(st,'display','on');

