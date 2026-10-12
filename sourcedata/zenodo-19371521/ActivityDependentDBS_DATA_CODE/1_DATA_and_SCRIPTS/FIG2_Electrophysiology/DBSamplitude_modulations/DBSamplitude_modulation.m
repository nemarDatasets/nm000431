%% ========================================================================
% Figure 2f: Broadband gamma power across DBS amplitudes
% -------------------------------------------------------------------------
% This script:
%   1) Loads broadband gamma power from multiple participants
%   2) Compares gamma power across three DBS amplitudes:
%         - Lowest
%         - Intermediate
%         - Highest
%   3) Separates conditions:
%         - Rest (r)
%         - Walk (w)
%   4) Visualizes:
%         - Group distributions (boxplots)
%         - Median trends across amplitudes
%         - Individual data points (per hemisphere)
%
% Goal:
%   To assess how broadband gamma power changes as DBS amplitude increases,
%   and whether this modulation differs between rest and walking.
%
% --> Fig 2f
% ========================================================================

clc; clear; 

%% --- Define data path and participants
Path   = ['DATA', filesep, 'P'];
new_ID = {'2','3','5','8','D24','D30','D34','D35'};

%% --- Load broadband gamma power
% Expected structure:
%   Rows (6):
%       1 = Lowest amplitude (Rest)
%       2 = Lowest amplitude (Walk)
%       3 = Intermediate amplitude (Rest)
%       4 = Intermediate amplitude (Walk)
%       5 = Highest amplitude (Rest)
%       6 = Highest amplitude (Walk)
%
%   Columns:
%       Each column = one hemisphere

Gamma = [];

for i = 1:length(new_ID)
    load([Path, new_ID{i}, filesep, 'broadband_gamma.mat']);  % loads variable 'gamma'
    Gamma = [Gamma, gamma];   % concatenate across participants
end


%% ========================================================================
% Plot: distribution of gamma power across amplitudes
% ========================================================================

figure('Name', 'Broadband Gamma Power'); hold on

% Group labels (6 conditions × N hemispheres)
G = [ ...
    1*ones(1, size(Gamma,2)), ...
    2*ones(1, size(Gamma,2)), ...
    3*ones(1, size(Gamma,2)), ...
    4*ones(1, size(Gamma,2)), ...
    5*ones(1, size(Gamma,2)), ...
    6*ones(1, size(Gamma,2)) ];

% Boxplot (transpose to match grouping)
boxplot(Gamma', ...
    'Labels', {'Low REST','Low WALK', ...
               'Intermediate REST','Intermediate WALK', ...
               'High REST','High WALK'}, ...
    'Symbol','', 'Notch','off');

title('Broadband gamma power vs DBS amplitude')

% Separate amplitude levels visually
xline([2.5 4.5], '--k');


%% ========================================================================
% Plot median trends across amplitudes
% ========================================================================

% Rest (black): positions 1,3,5
plot([1 3], [median(Gamma(1,:),'omitnan') median(Gamma(3,:),'omitnan')], ...
    '--k', 'LineWidth', 0.5);
plot([3 5], [median(Gamma(3,:),'omitnan') median(Gamma(5,:),'omitnan')], ...
    '--k', 'LineWidth', 0.5);

% Walk (red): positions 2,4,6
plot([2 4], [median(Gamma(2,:),'omitnan') median(Gamma(4,:),'omitnan')], ...
    '--r', 'LineWidth', 0.5);
plot([4 6], [median(Gamma(4,:),'omitnan') median(Gamma(6,:),'omitnan')], ...
    '--r', 'LineWidth', 0.5);


%% ========================================================================
% Color boxplots (Rest = black, Walk = red)
% ========================================================================

h_boxes = findobj(gca, 'Tag', 'Box');

% Order is reversed internally → flip color order if needed
box_colors = {'r','k','r','k','r','k'};  

for j = 1:length(h_boxes)
    patch(get(h_boxes(j), 'XData'), get(h_boxes(j), 'YData'), ...
        box_colors{j}, 'FaceAlpha', 0.4, 'EdgeColor', 'none');
end

% Color outliers consistently
h_outliers = findobj(gca, 'Tag', 'Outlier');
for j = 1:length(h_outliers)
    set(h_outliers(j), ...
        'MarkerEdgeColor', box_colors{min(j,length(box_colors))}, ...
        'MarkerFaceColor', box_colors{min(j,length(box_colors))});
end


%% ========================================================================
% Overlay individual data points (paired per hemisphere)
% ========================================================================

for i = 1:size(Gamma, 2)   % each column = one hemisphere
    
    % Rest (black)
    scatter([1 3 5], [Gamma(1,i) Gamma(3,i) Gamma(5,i)], ...
        15, 'k', 'filled');
    
    % Walk (red)
    scatter([2 4 6], [Gamma(2,i) Gamma(4,i) Gamma(6,i)], ...
        15, 'r', 'filled');
end


%% ========================================================================
% Axis formatting
% ========================================================================

ylabel('Broadband gamma power')
xlabel('DBS amplitude condition')
ylim([min(Gamma(:))*0.9, max(Gamma(:))*1.1])


%% ========================================================================
% Two-way repeated-measures ANOVA
% Factors:
%   - Therapy: Rest vs Walk
%   - Amplitude: Low, Intermediate, High
% ========================================================================

clc

% --- Reorganize data: rows = subjects, columns = conditions
% --- Build table
% (Rest first, then Walk)
data = [ ...
    Gamma(1,:);  % Rest Low
    Gamma(3,:);  % Rest Mid
    Gamma(5,:);  % Rest High
    Gamma(2,:);  % Walk Low
    Gamma(4,:);  % Walk Mid
    Gamma(6,:)   % Walk High
]';

tbl = array2table(data, ...
    'VariableNames', {'R1','R2','R3','W1','W2','W3'});

% --- FIX: categorical factors
within = table( ...
    categorical([repmat("Rest",3,1); repmat("Walk",3,1)]), ...
    categorical([1;2;3;1;2;3]), ...
    'VariableNames', {'Therapy','Amplitude'});

% --- Fit model
rm = fitrm(tbl, 'R1-W3 ~ 1', 'WithinDesign', within);

% --- ANOVA
ranovatbl = ranova(rm, 'WithinModel', 'Therapy*Amplitude');
disp(ranovatbl)



%% ========================================================================
% Post-hoc comparisons
% ========================================================================

% --- Compare Rest vs Walk at each amplitude
mc_ther_by_amp = multcompare(rm, 'Therapy', 'By', 'Amplitude');
disp(mc_ther_by_amp)

% --- Compare amplitudes within each Therapy
mc_amp_by_ther = multcompare(rm, 'Amplitude', 'By', 'Therapy');
disp(mc_amp_by_ther)


%% --- Summary statistics (manuscript-ready)

fprintf('\n=== TWO-WAY RM-ANOVA ===\n');

% --- Activity (Rest vs Walk)
idx = strcmp(ranovatbl.Properties.RowNames, '(Intercept):Therapy');
idx_err = strcmp(ranovatbl.Properties.RowNames, 'Error(Therapy)');

fprintf('Activity: F(%d,%d) = %.2f, p = %.3g\n', ...
    ranovatbl.DF(idx), ranovatbl.DF(idx_err), ...
    ranovatbl.F(idx), ranovatbl.pValue(idx));


% --- Amplitude (Low / Mid / High)
idx = strcmp(ranovatbl.Properties.RowNames, '(Intercept):Amplitude');
idx_err = strcmp(ranovatbl.Properties.RowNames, 'Error(Amplitude)');

fprintf('Amplitude: F(%d,%d) = %.2f, p = %.3g\n', ...
    ranovatbl.DF(idx), ranovatbl.DF(idx_err), ...
    ranovatbl.F(idx), ranovatbl.pValue(idx));


% --- Interaction
idx = strcmp(ranovatbl.Properties.RowNames, '(Intercept):Therapy:Amplitude');
idx_err = strcmp(ranovatbl.Properties.RowNames, 'Error(Therapy:Amplitude)');

fprintf('Interaction: F(%d,%d) = %.2f, p = %.3g\n', ...
    ranovatbl.DF(idx), ranovatbl.DF(idx_err), ...
    ranovatbl.F(idx), ranovatbl.pValue(idx));
