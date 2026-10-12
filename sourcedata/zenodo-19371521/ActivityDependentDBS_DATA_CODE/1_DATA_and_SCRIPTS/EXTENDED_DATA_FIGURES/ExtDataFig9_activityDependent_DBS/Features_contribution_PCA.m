%% ExtFig. 9c - Gait analysis: Principal Component (PC) contributions
% This script quantifies the contribution of gait parameters to the
% principal components that best capture therapy-dependent changes
% in gait under activity-dependent DBS relative to standard-of-care DBS.
%
% For each participant, it:
% 1) loads PCA loadings computed from gait parameters,
% 2) selects the two most informative PCs (based on Fisher score),
% 3) computes the relative contribution of each parameter (squared loading),
% 4) groups parameters into biomechanical domains,
% 5) aggregates contributions at the domain level,
% 6) visualizes domain-level contributions for the selected PCs.
%
% Input:
% - PCA loadings for gait parameters (per participant and side)
%
% Output:
% - Bar plots showing the contribution (%) of each biomechanical domain
%   to the selected principal components
%
% Author: Valeria de Seta
% Date: 10/04/2026
%
% --> Extended Data Figure 9

close all
clear all
clc
addpath(genpath('src/'))

%% Input
data_folder   = ['DATA',filesep];
saving_folder = ['RESULTS',filesep];

participants   = {'P1','P3','P4'};
affected_side  = {'R','R','R'}; % side used for analysis
best_PCs       = {{'PC1','PC3'},{'PC1','PC5'},{'PC1','PC2'}}; % PCs selected via Fisher score

% Create output folder if needed
savePath = fullfile(saving_folder);
if ~exist(fullfile(savePath),'dir')
    mkdir(fullfile(savePath));
end

%% Loop across participants
for p = 1:length(participants)

    participant_ID = participants{p};
    side = affected_side{p};
    PCs  = best_PCs{p};

    %% Load PCA loadings for the selected side
    filename = strcat('all_features_loadings_',side);
    data = readtable(fullfile(data_folder,participant_ID,strcat(filename,'.csv')));

    %% Extract parameter names and PC loadings
    parameters  = data.Var1;
    PC1_weights = data.(PCs{1}); % first PC of interest
    PC2_weights = data.(PCs{2}); % second PC of interest

    % Use squared loadings to quantify contribution (variance explained)
    PC1_weights_squared = PC1_weights.^2;
    PC2_weights_squared = PC2_weights.^2;

    % Total contribution (normalization factor)
    PC1_sum = sum(PC1_weights_squared);
    PC2_sum = sum(PC2_weights_squared);

    %% Sort parameters by contribution (descending)
    [PC1_w_sort,idx_PC1_sort] = sort(PC1_weights_squared,'descend');
    [PC2_w_sort,idx_PC2_sort] = sort(PC2_weights_squared,'descend');

    PC1_par = parameters(idx_PC1_sort);
    PC2_par = parameters(idx_PC2_sort);

    %% Convert contributions to percentage of total variance
    PC1_perc = PC1_w_sort / PC1_sum * 100;
    PC2_perc = PC2_w_sort / PC2_sum * 100;

    %% Group parameters into biomechanical domains
    % This grouping allows interpretation of PCs in terms of functional
    % components of gait (e.g., step timing, joint kinematics, trunk motion).
    groups_id = {'pc','step','Foot','Heel','Leg','Ank','Kne','Hip',...
        'Tib','Femoral','Trunk','Arm','Radial','Elbow','Hum',...
        'Sho','time','prop','mass_center'};

    % --- PC1 grouping
    groups_PC1_perc = [];
    groups_PC1_par  = [];

    for g = 1:length(groups_id)

        % Identify parameters belonging to the current domain
        idx_PC1 = find(contains(PC1_par,groups_id{g},'IgnoreCase',true));

        % Aggregate contribution within the domain
        groups_PC1_perc(g) = sum(PC1_perc(idx_PC1));
        groups_PC1_par{g}  = PC1_par(idx_PC1);

        % Remove assigned parameters to avoid double counting
        PC1_perc(idx_PC1) = [];
        PC1_par(idx_PC1)  = [];
    end
    clear idx_PC1

    % --- PC2 grouping (same logic)
    for g = 1:length(groups_id)

        idx_PC2 = find(contains(PC2_par,groups_id{g},'IgnoreCase',true));

        groups_PC2_perc(g) = sum(PC2_perc(idx_PC2));
        groups_PC2_par{g}  = PC2_par(idx_PC2);

        PC2_perc(idx_PC2) = [];
        PC2_par(idx_PC2)  = [];
    end
    clear idx_PC2

    %% Consistency check
    % Ensure that all parameters were assigned to a domain
    len = cellfun(@length, groups_PC1_par);
    par_considered = sum(len);

    if length(parameters) ~= par_considered
        disp(['Warning: ',num2str(length(parameters)-par_considered),' parameters not assigned to any group'])
        allStrings = vertcat(groups_PC1_par{:});
        diff_par = setdiff(parameters, allStrings);
    end

    %% Sort domains by contribution (descending)
    [groups_PC1_sort,idx_PC1_group] = sort(groups_PC1_perc,'descend');
    [groups_PC2_sort,idx_PC2_group] = sort(groups_PC2_perc,'descend');

    groups_PC1_par_sort = groups_PC1_par(idx_PC1_group);
    groups_id_PC1_sort  = groups_id(idx_PC1_group);

    % NOTE: PC2 is reordered according to PC1 ranking for direct comparison
    groups_PC2_par_sort = groups_PC2_par(idx_PC1_group);

    %% Visualization: domain-level contributions for selected PCs
    contributions = [groups_PC1_sort, groups_PC2_perc(idx_PC1_group)]';

    N = length(groups_id);

    % Labels for plotting
    pc_label    = [repmat(PCs(1),N,1); repmat(PCs(2),N,1)];
    group_label = repmat(groups_id_PC1_sort(:), 2, 1);

    title_fig = strcat(participant_ID,'_Contribution of Each Domain to-',...
        PCs{1},'-and-',PCs{2});

    % Use gramm for grouped bar visualization
    g = gramm('x', group_label, 'y', contributions, 'color', pc_label);
    g.stat_summary('geom','bar','width',0.8,'dodge',1);

    g.set_names('x','Biomechanical domain',...
        'y','Contribution (%)',...
        'color','PC');

    g.set_order_options('x',0,'color',0)
    g.set_title(title_fig);

    % Improve readability
    g.axe_property('XTickLabelRotation',45);
    g.set_text_options('font','Helvetica','base_size',14,...
        'legend_title_scaling',1.0,'label_scaling',1.1,'legend_scaling',1.0);

    % Black vs grey for the two PCs
    g.set_color_options('map',[0,0,0; 0.827,0.827,0.827]);

    % Plot
    figure('Position',[100 100 800 550]);
    g.draw

    %% Save figure
    %saveas(gcf,fullfile(savePath,title_fig), 'png')
    %print(gcf, fullfile(savePath,title_fig), '-dpdf', '-painters');

end