%% ========================================================================
% Correlate gait parameters with STN band power (per patient)
% -------------------------------------------------------------------------
% For each patient, this script:
%   - Extracts gait metrics and LFP band power across conditions
%   - Plots scatter relationships (LEFT and RIGHT hemispheres separately)
%   - Fits linear models (GLM or LME) between gait and power
%   - Computes correlation coefficients and statistics
%   - Stores results for group-level analysis
% ========================================================================

clc; clear
warning off


%% --- Define cohort and experimental conditions
patients   = [1, 3, 4, 5, 6, 7, 8, 9, 10];
conditions = {'125Hz', '15mins', '30mins', '45mins'};
cols4conds = ['b'; 'm'; 'g'; 'r'; 'y'];   % Colors for plotting

% Gait features to analyze
features = {'time_turns','duration','n_steps','speed'};

plot_figure = true;   % Enable/disable plotting
glmm = true;          % If true → GLM; else → LME

method = 1;           % 1 = use flattened power, else raw power



%% --- Load data
load(['Correlation_Results',filesep,'GAIT_PARAMETERS.mat'])   % Gait metrics per condition
load(['Correlation_Results',filesep,'LFP_POWER.mat'])         % LFP band power per condition


%% ========================================================================
% Main loop: process each patient independently
% ========================================================================
results = struct;

for n_patient = 1:length(patients)

    patientNum = patients(n_patient);
    patientNum_str = num2str(patientNum);

    % --- Extract gait data
    results_gait = results_PDgait.(['PD' patientNum_str]);
    
    % List available gait conditions
    conditions_gait = [];
    for i = 1:length(results_gait)
        conditions_gait = [conditions_gait, convertCharsToStrings(results_gait(i).condition)];
    end

    % --- Extract LFP power data
    results_feats = results_PDpsd.(['PD' patientNum_str]);

    % List available LFP conditions
    conditions_feats = [];
    for i = 1:length(results_feats)
        conditions_feats = [conditions_feats, convertCharsToStrings(results_feats(i).condition)];
    end

    powers = {'LowBeta', 'HighBeta', 'Gamma'};


    %% --- Loop over gait features
    for f = 1:length(features)

        % Initialize storage for this feature
        power_left  = struct;
        power_right = struct;
        var = [];       % Gait variable
        group = [];     % Condition labels

        % Initialize band containers
        for p = 1:length(powers)
            power_left.(powers{p})  = [];
            power_right.(powers{p}) = [];
        end


        %% --- Initialize figure (optional)
        if plot_figure
            figure(f); hold on;
            set(gcf,'color','w','position',[260 482 1200 919]);
            sgtitle(patientNum_str)

            % LEFT (odd columns) / RIGHT (even columns)
            subplot(3,2,1); hold on; ylabel('Low Beta')
            subplot(3,2,2); hold on; ylabel('Low Beta')
            subplot(3,2,3); hold on; ylabel('High Beta')
            subplot(3,2,4); hold on; ylabel('High Beta')
            subplot(3,2,5); hold on; ylabel('Gamma')
            subplot(3,2,6); hold on; ylabel('Gamma')
        end


        %% --- Loop over conditions
        for i = 1:length(conditions)

            % Match condition in gait data
            idx_gait = find(conditions_gait == conditions{i});
            if isempty(idx_gait)
                % Handle missing condition
                idx_gait = length(results_gait)+1;
                results_gait(idx_gait).condition = conditions{i};
            end

            % Match condition in LFP data
            idx_feats = find(conditions_feats == conditions{i});

            % Proceed only if both gait and LFP data exist
            if ~isempty(results_gait(idx_gait).(features{f})) && ...
               ~isempty(results_feats(idx_feats).LEFT)

                % Extract gait variable
                var_new = results_gait(idx_gait).(features{f});
                var     = [var; var_new];
                group   = [group; i * ones(size(var_new))];

                % --- Loop over frequency bands
                for p = 1:length(powers)

                    % Select appropriate power metric
                    if method == 1
                        if f ~= 1
                            p_left  = results_feats(idx_feats).LEFT.(powers{p}).Power_flat;
                            p_right = results_feats(idx_feats).RIGHT.(powers{p}).Power_flat;
                        else
                            p_left  = results_feats(idx_feats).LEFT.(powers{p}).Power_flat_turn;
                            p_right = results_feats(idx_feats).RIGHT.(powers{p}).Power_flat_turn;
                        end
                    else
                        if f ~= 1
                            p_left  = results_feats(idx_feats).LEFT.(powers{p}).Power;
                            p_right = results_feats(idx_feats).RIGHT.(powers{p}).Power;
                        else
                            p_left  = results_feats(idx_feats).LEFT.(powers{p}).Power_turn;
                            p_right = results_feats(idx_feats).RIGHT.(powers{p}).Power_turn;
                        end
                    end

                    % Store values
                    power_left.(powers{p})  = [power_left.(powers{p}), p_left];
                    power_right.(powers{p}) = [power_right.(powers{p}), p_right];

                    % --- Plot scatter
                    if plot_figure
                        subplot(3,2,2*p-1)
                        plot(var_new, p_left, 'o', 'MarkerFaceColor', cols4conds(i))

                        subplot(3,2,2*p)
                        plot(var_new, p_right, 'o', 'MarkerFaceColor', cols4conds(i))
                    end
                end
            end
        end


        %% --- Fit models and compute correlations
        for p = 1:length(powers)

            % ================= LEFT =================
            power = power_left.(powers{p});

            if glmm
                mdl = fitglm(var, power);
            else
                data = table(power, var', group, 'VariableNames', {'feat','beta','Group'});
                mdl = fitlm(data, 'feat ~ beta');
            end

            y_est = polyval(flip(mdl.Coefficients.Estimate), var);
            cc = corrcoef(power, var);

            % Store results
            results.(features{f}).LEFT.(powers{p}).coeff(n_patient) = mdl.Coefficients.Estimate(2);
            results.(features{f}).LEFT.(powers{p}).p_val(n_patient) = mdl.Coefficients.pValue(2);
            results.(features{f}).LEFT.(powers{p}).cc(n_patient)    = cc(1,2);
            results.(features{f}).LEFT.(powers{p}).patients(n_patient) = string(patientNum_str);

            % Plot fit
            if plot_figure
                subplot(3,2,2*p-1)
                plot(var, y_est, '--', 'Color', [0.7 0.7 0.7])
                xlabel(join(split(features{f},'_'),'-'))
            end


            % ================= RIGHT =================
            power = power_right.(powers{p});

            if glmm
                mdl = fitglm(var, power);
            else
                data = table(power, var', group, 'VariableNames', {'feat','beta','Group'});
                mdl = fitlme(data, 'feat ~ beta');
            end

            y_est = polyval(flip(mdl.Coefficients.Estimate), var);
            cc = corrcoef(power, var);

            % Store results
            results.(features{f}).RIGHT.(powers{p}).coeff(n_patient) = mdl.Coefficients.Estimate(2);
            results.(features{f}).RIGHT.(powers{p}).p_val(n_patient) = mdl.Coefficients.pValue(2);
            results.(features{f}).RIGHT.(powers{p}).cc(n_patient)    = cc(1,2);
            results.(features{f}).RIGHT.(powers{p}).patients(n_patient) = string(patientNum_str);

            % Plot fit
            if plot_figure
                subplot(3,2,2*p)
                plot(var, y_est, '--', 'Color', [0.7 0.7 0.7])
                xlabel(join(split(features{f},'_'),'-'))
            end
        end


    end
end


%% --- Save results
%save(['Correlation_Results/results.mat'],'results')