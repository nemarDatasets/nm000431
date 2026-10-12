function [data_all,diff_avg,diff_std] = plot_radar_conditions(params_table_all, info_table, parameters, side, rmv_first_last,saving_path,ref_cond,lim_tag,std_flag,avg_type)

    % Creates radar plots of specific parameters across multiple conditions. 
    % The data for the parameters are shown for the selected side. 
    % This function is useful for visualizing and comparing multiple parameters across different conditions.
    % Inputs:
    % - params_table_all: Contains the parameter data for each condition.
    % - info_table:       Contains metadata for each condition. Each structure has fields such as name (used for labeling) and color (used for color-coding the plots).
    % - parameters:       Parameters to plot
    % - side:             String reporting the hemibody to use (R/L)
    % - rmv_first_last:   Whether to remove first and last recordings
    % - saving_path:      Path where to save the polar plots (fig, png- format)
    % - ref_cond:         Refernce condition for % of change (standard therapy)
    % - lim_tag:          Limits for polar plots ('CI': confidence interval,
    %                     'IQR':interquartil range), default: 'IQR'     
    % - std_flag:         Whether to plot the std in the polor plot (0: no,
    %                     1: yes), deafault: 1
    % - avg_type:         Whether to use the median or the mean as average
    %                     estimator, default 'median'
    % Author: Valeria de Seta, 09/04/2026

    if nargin < 7
        lim_tag = 'IQR';
    end
    if nargin < 8
        std_flag = 0;
    end
    if nargin < 9
        avg_type= 'median';
    end

    id = info_table(1).state;
    datas = [];
    parameters2 = {};
    labels = {};
    for p = 1:length(parameters)
        par_dist_cond = [];
        for rec = 1:length(params_table_all)

            parameter = parameters{p};
            parameters2{p} = join(split(parameter, "_"), "-");

                types = params_table_all(rec).(side).Type;
                values = params_table_all(rec).(side).(parameter)*100; % multiply by 100 to show decimal units
    
                if rmv_first_last
                    idx_remove = find(types == "FIRST");
                    idx_remove = union(idx_remove, find(types == "LAST"));
                    idx_remove = union(idx_remove, find(types == "LASTSTEP"));  
                    values(idx_remove) = [];
                end
                values = rmoutliers(values);
                switch avg_type
                    case 'median'
                        datas(rec, p) = median(values, 'omitnan');
                    case 'mean'
                        datas(rec, p) = mean(values, 'omitnan');
                end
                datas_sem(rec, p) = std(values,'omitnan')/sqrt(length(values));
                datas_std(rec, p) = std(values,'omitnan')/sqrt(length(values));
                % distribution across conditions
                par_dist_cond = cat(1,par_dist_cond,values);
                labels{rec} = info_table(rec).name{1};  
        end
        par_dist_cond_all{p} = par_dist_cond;
    end
    % % of difference:
    [row, col, page] = ind2sub(size(datas), find(datas == 0));
    datas(:,col) = [];
    parameters2(col) = [];
    par_dist_cond(col) = [];
    datas_sem(:,col,:) = [];
    datas_std(:,col,:) = [];

    ref_idx = strcmp(labels,ref_cond);
    diff_avg = round(((datas(~ref_idx,:)-datas(ref_idx,:))./abs(datas(ref_idx,:))*100),2);
    diff_std = round(((datas_std(~ref_idx,:)-datas_std(ref_idx,:))./abs(datas_std(ref_idx,:))*100),2);
    save(fullfile(saving_path,[id,'_NushuParms_diff_perc']),'diff_avg','diff_std')


    % radar plot:
    colors = reshape({info_table.color}, [], 1);
    colors_rgb = cell2mat(cellfun(@(h) sscanf(h(2:end), '%2x%2x%2x', [1 3]), ...
                       colors, 'UniformOutput', false)) / 255;

    for p = 1: length(par_dist_cond_all)
        switch lim_tag
            case 'CI'
                lim_inf_sup(:,p)= prctile(par_dist_cond_all{p},[5 95]);
            case 'IQR'
                lim_inf_sup(:,p)= prctile(par_dist_cond_all{p},[25 75]);
        end
    end

    
    fig1 = figure(1);
    s.AxesLimits = [lim_inf_sup(1,:); lim_inf_sup(2,:)]; % limits defined by the prctile of the distribution across conditions
    s = spider_plot_class(datas,'AxesLimits', s.AxesLimits);
    s.AxesLabels = parameters2;
    if ~isempty(colors_rgb)
        s.Color = colors_rgb;
    end
    s.FillOption = 'on';
    s.FillTransparency = 0.03;
    s.LegendLabels = labels;
    s.LegendHandle.Location = 'northeastoutside';
    s.AxesLabelsEdge = 'none';
    s.LabelFontSize = 16;
    s.LineWidth = 4;
    title(side,'FontSize',22)
    saveas(fig1,fullfile(saving_path,[id,'_radarplot_',side,'_',lim_tag]), 'fig')
    saveas(fig1,fullfile(saving_path,[id,'_radarplot_',side,'_',lim_tag]), 'png')
    clear ind_equal s 


    % Plot STD
    if std_flag
        datas_up = datas + datas_sem;
        datas_lw = datas - datas_sem;
        data_all = [datas; datas_up; datas_lw];
        color_all = [colors_rgb(1,:); colors_rgb(2,:); colors_rgb(1,:)*0.5; colors_rgb(2,:)*0.5;colors_rgb(1,:)*0.8; colors_rgb(2,:)*0.8];
        labels_all = [labels,labels+"-up", labels+"-lw"];

        fig2 = figure(2); 
        if any(data_all>lim_inf_sup(2,:),'all')
            [x,y] = find(data_all>lim_inf_sup(2,:));
            lim_inf_sup(2,y) = data_all(x,y);
        end
        if any(data_all<lim_inf_sup(1,:),'all')
            [x,y] = find(data_all <lim_inf_sup(1,:));
            lim_inf_sup(1,y,1) = data_all(x,y,1);
        end
        s.AxesLimits = [lim_inf_sup(1,:); lim_inf_sup(2,:)]; % limits defined by the prctile of the distribution across conditions
        s = spider_plot_class(data_all,'AxesLimits', s.AxesLimits);
        s.AxesLabels = parameters2;
        if ~isempty(color_all)
            s.Color = color_all;
        end
        s.FillOption = 'off';
        s.FillTransparency = 0.05;
        s.LegendLabels = cellstr(labels_all);
        s.LegendHandle.Location = 'northeastoutside';
        s.AxesLabelsEdge = 'none';
        title(side,'FontSize',22)
        saveas(fig2,fullfile(saving_path,[id,'_radarplot_',side,'_sem_',lim_tag]), 'fig')
        saveas(fig2,fullfile(saving_path,[id,'_radarplot_',side,'_sem_',lim_tag]), 'png')
        clear s 

    end
end