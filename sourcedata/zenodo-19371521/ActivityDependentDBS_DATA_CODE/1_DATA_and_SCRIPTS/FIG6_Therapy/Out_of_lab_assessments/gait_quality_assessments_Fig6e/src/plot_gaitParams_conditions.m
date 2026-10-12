function [table_pval,stat_struct_allpar,N_gait_cycles] = ...
    plot_gaitParams_conditions(params_table_all, info_table, parameters, ...
    side, p_val, test, plot_box, plot_scatter, rmv_first_last, ...
    params_healthy_mean, toSave, saveFolder)

% This function compares gait parameters across therapeutic conditions
% for the selected body side and optionally visualizes their distributions.
%
% For each gait parameter, it:
% 1) extracts the values for the selected side under each condition,
% 2) optionally removes gait cycles corresponding to the beginning and
%    end of the recordings,
% 3) removes outliers,
% 4) displays the distribution of values across conditions,
% 5) performs pairwise statistical comparisons between conditions,
% 6) stores p-values and test statistics for all parameters.
%
% Inputs:
% - params_table_all: structure containing gait parameter tables for all
%   therapeutic conditions
% - info_table: metadata describing each condition, including names and
%   plot colors
% - parameters: list of gait parameters to compare
% - side: selected side ('R' or 'L')
% - p_val: statistical significance threshold
% - test: statistical test to use ('ranksum' or 'ttest')
% - plot_box: if true, display box plots; otherwise, display bar plots
% - plot_scatter: if true, overlay individual gait cycles on bar plots;
%   otherwise, show standard deviation error bars
% - rmv_first_last: if true, remove gait cycles labelled FIRST, LAST,
%   or LASTSTEP
% - params_healthy_mean: optional healthy reference values to overlay
% - toSave: if true, save generated figures
% - saveFolder: path to the saving folder
%
% Outputs:
% - table_pval: table of pairwise p-values for all gait parameters
% - stat_struct_allpar: structure containing test statistics for each
%   parameter and comparison
% - N_gait_cycles: number of gait cycles included for each condition
%
% Last edit: Valeria de Seta 08/04/2026

% Participant or session identifier used for figure naming
id = info_table(1).state;

%% Loop across gait parameters
for p = 1:length(parameters)

    datas = {};
    parameter = parameters{p};

    % Initialize figure for the current gait parameter
    fig = figure;
    clf;
    offset = (p-1)*20; % shift in pixels (~ few mm on screen)
    set(gcf,'position',[400+offset 400-offset 400 400],'color','w');
    hold on;
    set(gca, 'FontSize', 16);

    xtk = 1:length(params_table_all);

    %% Extract and display parameter values for each therapeutic condition
    for rec = 1:length(params_table_all)

        % Extract gait cycle labels and parameter values for the selected side
        types  = params_table_all(rec).(side).Type;
        values = params_table_all(rec).(side).(parameter);

        % Store the initial number of gait cycles for this condition
        N_gait_cycles(rec) = length(values);

        % Optionally remove gait cycles from the beginning and end of
        % the recording, as these may not reflect steady-state gait
        if rmv_first_last
            idx_remove = find(types == "FIRST");
            idx_remove = union(idx_remove, find(types == "LAST"));
            idx_remove = union(idx_remove, find(types == "LASTSTEP"));
            values(idx_remove(idx_remove>0)) = [];
        end

        % Remove outlier gait cycles before visualization and statistics
        values = rmoutliers(values);

        % Store cleaned values for later statistical comparison
        datas{rec} = values;

        % Extract display color for the current condition
        clr = info_table(rec).(["color" + side]);
        clr = info_table(rec).color;

        %% Plot distributions
        if ~plot_box
            % Bar plot of the mean value for this condition
            bar(xtk(rec), mean(values, 'omitnan'), ...
                'FaceColor', clr, 'EdgeColor', 'none')

            if plot_scatter
                % Overlay individual gait cycles
                scatter(xtk(rec)*ones(size(values)), values, ...
                    'filled', ...
                    'MarkerEdgeColor', 'none', ...
                    'MarkerFaceColor', clr*0.8, ...
                    'MarkerFaceAlpha', 0.6, ...
                    'HandleVisibility','off')
            else
                % Show standard deviation as error bar
                errorbar(xtk(rec), mean(values), std(values), ...
                    '.k', 'HandleVisibility','off')
            end
        else
            % Box plot showing the distribution for this condition
            b = boxchart(xtk(rec)*ones(size(values)), values);
            b.BoxFaceColor    = clr;
            b.BoxFaceAlpha    = 0.5;
            b.BoxEdgeColor    = clr;
            b.WhiskerLineColor = clr;
            b.MarkerColor     = clr;
        end
    end

    %% Figure formatting
    ylabel([join(split(string(parameter),'_'),' ')])
    title(side)
    xticks(xtk)
    xticklabels([info_table.name])

    % Overlay healthy reference value if provided
    if ~isempty(params_healthy_mean)
        yline(params_healthy_mean.(side).(parameter), ...
            'Color', [0.17 0.82 0.77], ...
            'LineWidth', 1, ...
            'DisplayName', strcat(side,'H'))
    end

    set(gca,'XTickLabelRotation', 90)

    %% Save figure if requested
    if toSave
        fig_folder = fullfile(saveFolder,'fig_params');
        if ~exist(fullfile(fig_folder),'dir')
            mkdir(fullfile(fig_folder));
        end
        saveas(fig, fullfile(fig_folder,[id,'_',parameter,'_',side,'.png']))
        saveas(fig, fullfile(fig_folder,[id,'_',parameter,'_',side,'.fig']))
    end

    %% Pairwise statistics across therapeutic conditions
    % Each condition is compared against all others for the current parameter
    combis = nchoosek(1:length(params_table_all),2);
    stats_recs   = [];
    stats_struct = [];
    yMaxs = -10000000;

    for n = 1:size(combis, 1)

        cond1 = datas{combis(n,1)};
        cond2 = datas{combis(n,2)};

        switch test
            case 'ranksum'
                % Non-parametric comparison between conditions
                [stats_recs(n,1), h, stats_struct{n}] = ...
                    ranksum(cond1, cond2, 'alpha', p_val);

            case 'ttest'
                % Two-sample t-test with unequal variance
                [h, stats_recs(n,1), ~, stats_struct{n}] = ...
                    ttest2(cond1', cond2', 'Alpha', p_val, ...
                    'Vartype', 'unequal');
        end
    end

    % Overlay healthy reference again if needed
    if ~isempty(params_healthy_mean)
        yline(params_healthy_mean.(side).(parameter), ...
            'Color', [0.17 0.82 0.77], ...
            'LineWidth', 1, ...
            'DisplayName', strcat(side,'H'))
    end

    %% Store p-values and test statistics for the current parameter
    pval_all(p) = stats_recs';
    stat_struct_allpar{p} = stats_struct;
end

%% Convert p-values to output table
table_pval = array2table(pval_all, 'VariableNames', parameters);

end