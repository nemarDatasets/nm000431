% -------------------------------------------------------------------------
% This script visualizes hemisphere-level correlations between gait metrics
% and STN band power across frequency bands. It combines left and right
% hemispheres, excludes predefined artifacts, and performs Wilcoxon
% signed-rank tests against zero for each band.
% -------------------------------------------------------------------------

% --- Load precomputed correlation results
load(['Correlation_Results',filesep,'results.mat'])

%% --- Define analysis parameters
gaitParam  = 'speed';      % Gait variable to analyze (e.g., speed, stride length)
feature    = 'cc';         % Feature of interest (e.g., correlation coefficient)

bands = {'LowBeta', 'HighBeta', 'Gamma'};   % Frequency bands to compare

% Extract patient identifiers (assumed same across bands/hemispheres)
patients = results.(gaitParam).LEFT.LowBeta.patients;


%% --- Remove specific patient (artifact / exclusion)
% Identify patient "PD5" and set their Gamma values to NaN (incorrect computation)
idx = find(patients == "5");

results.(gaitParam).LEFT.Gamma.(feature)(idx)  = nan;
results.(gaitParam).RIGHT.Gamma.(feature)(idx) = nan;


%% --- Plot distributions across bands (LEFT + RIGHT combined)
figure; hold on;
set(gca,'fontsize',16,'FontName','Arial');
set(gcf,'color','w');

for b = 1:length(bands)
    
    % --- Concatenate LEFT and RIGHT hemisphere values
    values = [ ...
        results.(gaitParam).LEFT.(bands{b}).(feature), ...
        results.(gaitParam).RIGHT.(bands{b}).(feature) ...
    ];
    
    % --- Create labels (patient + hemisphere)
    labels = [patients + "L", patients + "R"];
    
    % --- Boxplot for current band
    boxchart(b * ones(size(values)), values, ...
        'BoxFaceColor', 'b');
    
    % --- Overlay individual data points
    scatter(b * ones(size(values)), values, 'o', 'filled', ...
        'MarkerEdgeColor','none', 'MarkerFaceColor','b');

    % --- Non-parametric test: values vs 0 (Wilcoxon signed-rank test)
    [p, ~, stats] = signrank(values, 0);

    fprintf('%s: n=%d, median=%.3f, W=%d, p=%.3g\n', ...
        bands{b}, sum(~isnan(values)), median(values,'omitnan'), stats.signedrank, p);
end

% --- Axis formatting
xticks(1:length(bands));
xticklabels(bands);
ylabel(feature)


