function [N_gait_cycles] = plot_gaitParams_recordings( ...
    params_table_all, info_recs, parameters, ...
    plot_box, plot_scatter, rmv_first_last, ...
    params_healthy_mean, toSave, saveFolder)

%% Gait parameters across recordings (Left vs Right comparison)
% This function visualizes gait parameters across multiple recordings,
% separately for the left and right sides, enabling direct comparison
% of gait dynamics across laps or sessions.
%
% For each parameter, it:
% 1) extracts values for left and right sides across recordings,
% 2) removes transient gait cycles (start/end) if requested,
% 3) removes outliers,
% 4) plots distributions for each recording,
% 5) displays left and right sides side-by-side for comparison.
%
% Input:
% - params_table_all: gait parameter tables for all recordings
% - info_recs: metadata (recording names, colors)
% - parameters: list of gait parameters to visualize
% - plot_box: if true → boxplots, else → bar plots
% - plot_scatter: overlay individual gait cycles (if bar plot)
% - rmv_first_last: remove transient gait cycles
% - params_healthy_mean: optional healthy reference values
% - toSave: save figures if true
% - saveFolder: output directory
%
% Output:
% - N_gait_cycles: number of gait cycles per recording and side
%
% Author: Valeria de Seta 09/04/2026

id = info_recs(1).state;

%% Loop across gait parameters
for p = 1:length(parameters)

    parameter = parameters{p};
    sides = {'L','R'};

    % Create one figure per parameter with side-by-side subplots
    fig = figure;
    clf;
    set(fig,'position',[400 400 800 400],'color','w'); % wider for side-by-side

    %% Loop across sides (Left / Right)
    for i = 1:length(sides)

        side = sides{i};

        % Create subplot: L (left) and R (right)
        subplot(1,2,i); hold on;
        set(gca,'FontSize',16);

        xtk = 1:length(params_table_all);

        %% Loop across recordings
        for rec = 1:length(params_table_all)

            % Extract gait cycles and parameter values
            types  = params_table_all(rec).(side).Type;
            values = params_table_all(rec).(side).(parameter);

            % Store number of gait cycles
            N_gait_cycles(rec,i) = length(values);

            % Remove transient gait cycles (start/end of walking)
            if rmv_first_last
                idx_remove = find(types == "FIRST");
                idx_remove = union(idx_remove, find(types == "LAST"));
                idx_remove = union(idx_remove, find(types == "LASTSTEP"));
                values(idx_remove(idx_remove>0)) = [];
            end

            % Remove outliers
            values = rmoutliers(values);

            % Extract color for this recording
            clr = info_recs(rec).color;

            %% Plot distributions
            if ~plot_box
                % Mean bar plot
                bar(xtk(rec), mean(values,'omitnan'), ...
                    'FaceColor', clr, 'EdgeColor', 'none');

                if plot_scatter
                    % Overlay individual gait cycles
                    scatter(xtk(rec)*ones(size(values)), values, ...
                        'filled', ...
                        'MarkerEdgeColor','none', ...
                        'MarkerFaceColor',clr*0.8, ...
                        'MarkerFaceAlpha',0.6, ...
                        'HandleVisibility','off');
                else
                    % Standard deviation error bars
                    errorbar(xtk(rec), mean(values), std(values), ...
                        '.k','HandleVisibility','off');
                end
            else
                % Boxplot visualization
                b = boxchart(xtk(rec)*ones(size(values)), values);
                b.BoxFaceColor    = clr;
                b.BoxFaceAlpha    = 0.5;
                b.BoxEdgeColor    = clr;
                b.WhiskerLineColor = clr;
                b.MarkerColor     = clr;
            end
        end

        %% Axis formatting
        ylabel([join(split(string(parameter),'_'),' ')])
        title(['Side: ', side])
        xticks(xtk)
        %        xticklabels([info_recs.name])
        loop_labels = cell(1,length(info_recs));

        for i = 1:length(info_recs)

            name = info_recs(i).name{1};

            if contains(name,'aDBS') && ~contains(name,'std')
                % activity-dependent DBS
                if contains(name,'1')
                    loop_labels{i} = 'Loop3 actDeptDBS';
                elseif contains(name,'2')
                    loop_labels{i} = 'Loop4 actDeptDBS';
                end
            else
                % standard-of-care DBS
                if contains(name,'11')
                    loop_labels{i} = 'Loop1 aDBS';
                elseif contains(name,'12')
                    loop_labels{i} = 'Loop2 aDBS';
                elseif contains(name,'21')
                    loop_labels{i} = 'Loop5 aDBS';
                elseif contains(name,'22')
                    loop_labels{i} = 'Loop6 aDBS';
                end
            end

        end

        xticklabels(loop_labels)

        set(gca,'XTickLabelRotation',90)

        % Healthy reference (if available)
        if ~isempty(params_healthy_mean)
            yline(params_healthy_mean.R.(parameter), ...
                'Color',[0.17 0.82 0.77],'LineWidth',1,'DisplayName','RH');
            yline(params_healthy_mean.L.(parameter), ...
                'Color',[0.17 0.82 0.77]./2,'LineWidth',1,'DisplayName','LH');
        end

    end

    sgtitle([id,' - ', strrep(parameter,'_',' ')])

    %% Save figure
    if toSave
        fig_folder = fullfile(saveFolder,'fig_params_allrecs');
        if ~exist(fig_folder,'dir')
            mkdir(fig_folder);
        end

        saveas(fig, fullfile(fig_folder,[id,'_',parameter,'_LR.png']))
        saveas(fig, fullfile(fig_folder,[id,'_',parameter,'_LR.fig']))
    end

end
end