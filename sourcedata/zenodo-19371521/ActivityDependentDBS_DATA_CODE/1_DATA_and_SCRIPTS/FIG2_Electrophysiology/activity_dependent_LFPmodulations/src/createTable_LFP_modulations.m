function [TT_ALL_PATS, ALL_PATS_whichBandsNotConsidered] = ...
    createTable_LFP_modulations(pats, conds, pathData, plot_PSDs, plot_Powers)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Extract band-specific LFP power across states and conditions
%
% INPUTS:
%   pats        : vector of patient IDs (e.g., [101 102 ...])
%   conds       : cell array of conditions (e.g., {'OFF','ON'})
%   dataPath    : folder containing PSD files
%   plot_PSDs   : boolean, plot spectral fits - aperiodic / periodic check
%   plot_Powers : boolean, plot band power trajectories - band power trajectories
%
% OUTPUTS:
%   TT_ALL_PATS : table with band powers per hemisphere
%   ALL_PATS_whichBandsNotConsidered : log of excluded bands
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%% -------------------------------------------------------------------------
% Parameters
% -------------------------------------------------------------------------

% defines "bands" structure
load(['..',filesep,'..',filesep,'FrequencyBands_allParticipants.mat']);

% Anatomical inclusion
anat2consider = [-1,1,2];

% Artefacted hemispheres
t_hemsPats_artefacted = [1231, 1252];

%% -------------------------------------------------------------------------
% Storage
% -------------------------------------------------------------------------
ALL_PATS = [];
ALL_PATS_whichBandsNotConsidered = [];

%% -------------------------------------------------------------------------
% Loop over patients
% -------------------------------------------------------------------------
for pat_i = 1:length(pats)
    
    patientNum = pats(pat_i);
    fprintf('\n====================\nPD%d\n', patientNum);
    
    for iu = 1:length(conds)
        
        cond_exp = conds{iu};
        
        % Hemisphere type
        HemType = table( ...
            bands.(['PD',num2str(patientNum)]).L_type, ...
            bands.(['PD',num2str(patientNum)]).R_type, ...
            'VariableNames',{'LEFT','RIGHT'});
        
        %% -----------------------------------------------------------------
        % Load data
        % -----------------------------------------------------------------
        fname = [pathData,'PSDperState_PD',num2str(patientNum),'_',cond_exp,'.mat'];
        
        if ~exist(fname,'file')
            fprintf('File not found: %s\n', fname);
            continue;
        end
        
        load(fname); % loads Pw

        %% -----------------------------------------------------------------
        % Plot PSDs
        % -----------------------------------------------------------------
        fn_1 = 'fooof_sit';
        fn_2 = 'fooof_stand';
        fn_3 = 'fooof_walk';

        tit_1 = 'Sit';
        tit_2 = 'Stand';
        tit_3 = 'Walk';

        if plot_PSDs

            figure(229); clf;
            set(gcf,'Position',[230 239 929 488],'Color','w','Name',['PD',num2str(patientNum)]);

            % LEFT
            subplot(1,2,1); hold on
            plot(Fo.(fn_1).LEFT.F, Fo.(fn_1).LEFT.aperiodic + Fo.(fn_1).LEFT.periodic, 'k');
            plot(Fo.(fn_2).LEFT.F, Fo.(fn_2).LEFT.aperiodic + Fo.(fn_2).LEFT.periodic, 'b');
            plot(Fo.(fn_3).LEFT.F, Fo.(fn_3).LEFT.aperiodic + Fo.(fn_3).LEFT.periodic, 'r');
            title('LEFT periodic'); grid on
            set(gca,'XTick',[10,20,30,50,80,100])

            % RIGHT
            subplot(1,2,2); hold on
            plot(Fo.(fn_1).RIGHT.F, Fo.(fn_1).RIGHT.aperiodic + Fo.(fn_1).RIGHT.periodic, 'k');
            plot(Fo.(fn_2).RIGHT.F, Fo.(fn_2).RIGHT.aperiodic + Fo.(fn_2).RIGHT.periodic, 'b');
            plot(Fo.(fn_3).RIGHT.F, Fo.(fn_3).RIGHT.aperiodic + Fo.(fn_3).RIGHT.periodic, 'r');
            title('RIGHT periodic'); grid on
            set(gca,'XTick',[10,20,30,50,80,100])

        end
        
        %% -----------------------------------------------------------------
        % Extract power values (AUC_flat = only periodic component)
        % Rows: bands [LowBeta; HighBeta; Gamma]
        % Cols: states [sit, stand, walk]
        % -----------------------------------------------------------------
        field = 'AUC_flat';
        
        P_L = [
            Pw.Fc_sit.LEFT.LowBeta.(field),   Pw.Fc_stand.LEFT.LowBeta.(field),   Pw.Fc_walk.LEFT.LowBeta.(field);
            Pw.Fc_sit.LEFT.HighBeta.(field),  Pw.Fc_stand.LEFT.HighBeta.(field),  Pw.Fc_walk.LEFT.HighBeta.(field);
            Pw.Fc_sit.LEFT.Gamma.(field),     Pw.Fc_stand.LEFT.Gamma.(field),     Pw.Fc_walk.LEFT.Gamma.(field)
        ];
        
        P_R = [
            Pw.Fc_sit.RIGHT.LowBeta.(field),   Pw.Fc_stand.RIGHT.LowBeta.(field),   Pw.Fc_walk.RIGHT.LowBeta.(field);
            Pw.Fc_sit.RIGHT.HighBeta.(field),  Pw.Fc_stand.RIGHT.HighBeta.(field),  Pw.Fc_walk.RIGHT.HighBeta.(field);
            Pw.Fc_sit.RIGHT.Gamma.(field),     Pw.Fc_stand.RIGHT.Gamma.(field),     Pw.Fc_walk.RIGHT.Gamma.(field)
        ];
        
        %% -----------------------------------------------------------------
        % Artefact handling
        % -----------------------------------------------------------------
        isartefacted = [ ...
            ismember(patientNum*10+1, t_hemsPats_artefacted), ...
            ismember(patientNum*10+2, t_hemsPats_artefacted)];
        
        %% -----------------------------------------------------------------
        % Remove weak bands (based on OFF condition)
        % -----------------------------------------------------------------
        if strcmpi(cond_exp,'OFF')
            noBand_L = max(P_L,[],2) < 10;
            noBand_R = max(P_R,[],2) < 10;
        end
        
        P_L(noBand_L,:) = nan;
        P_R(noBand_R,:) = nan;
        
        ALL_PATS_whichBandsNotConsidered = [ ...
            ALL_PATS_whichBandsNotConsidered; ...
            [patientNum noBand_L' noBand_R']];
        
        %% -----------------------------------------------------------------
        % Label condition
        % -----------------------------------------------------------------
        isOFF = strcmpi(cond_exp,'OFF');
        
        %% -----------------------------------------------------------------
        % Plot powers
        % -----------------------------------------------------------------
        cols = ['k','r']; % OFF / ON

        if plot_Powers

            figure(231); clf;
            set(gcf,'Position',[864 -128 577 925],'Color','w')

            thisCol = cols(iu);
            ax = gobjects(6,1);

            % LEFT hemisphere
            ax(1) = subplot(3,2,1); hold on; grid on
            plot([1 2 3], P_L(1,:), 'o-', 'Color', thisCol)
            title(['LEFT LowBeta ', num2str(Bd.LEFT(2,1)),'-',num2str(Bd.LEFT(2,2))])

            ax(2) = subplot(3,2,3); hold on; grid on
            plot([1 2 3], P_L(2,:), 'o-', 'Color', thisCol)
            title(['LEFT HighBeta ', num2str(Bd.LEFT(3,1)),'-',num2str(Bd.LEFT(3,2))])

            ax(3) = subplot(3,2,5); hold on; grid on
            plot([1 2 3], P_L(3,:), 'o-', 'Color', thisCol)
            title(['LEFT Gamma ', num2str(Bd.LEFT(4,1)),'-',num2str(Bd.LEFT(4,2))])

            % RIGHT hemisphere
            ax(4) = subplot(3,2,2); hold on; grid on
            plot([1 2 3], P_R(1,:), 'o-', 'Color', thisCol)
            title(['RIGHT LowBeta ', num2str(Bd.RIGHT(2,1)),'-',num2str(Bd.RIGHT(2,2))])

            ax(5) = subplot(3,2,4); hold on; grid on
            plot([1 2 3], P_R(2,:), 'o-', 'Color', thisCol)
            title(['RIGHT HighBeta ', num2str(Bd.RIGHT(3,1)),'-',num2str(Bd.RIGHT(3,2))])

            ax(6) = subplot(3,2,6); hold on; grid on
            plot([1 2 3], P_R(3,:), 'o-', 'Color', thisCol)
            title(['RIGHT Gamma ', num2str(Bd.RIGHT(4,1)),'-',num2str(Bd.RIGHT(4,2))])

            % Axis formatting
            for k = 1:6
                set(ax(k),'XLim',[0.5 3.5], ...
                    'XTick',[1 2 3], ...
                    'XTickLabel',{tit_1,tit_2,tit_3})
                xtickangle(ax(k),45)
            end

            linkaxes(ax,'x')

        end

        %% -----------------------------------------------------------------
        % Store LEFT hemisphere
        % -----------------------------------------------------------------
        if ~isartefacted(1) && ismember(HemType.LEFT, anat2consider)
            ALL_PATS = [ALL_PATS; ...
                [isOFF, reshape(P_L',1,[]), 1, patientNum]];
        end
        
        %% -----------------------------------------------------------------
        % Store RIGHT hemisphere
        % -----------------------------------------------------------------
        if ~isartefacted(2) && ismember(HemType.RIGHT, anat2consider)
            ALL_PATS = [ALL_PATS; ...
                [isOFF, reshape(P_R',1,[]), 2, patientNum]];
        end
        
    end
end


% -------------------------------------------------------------------------
% Summary
% -------------------------------------------------------------------------
fprintf('\n---------------------------\n');
fprintf('Patients: %d\n', length(unique(ALL_PATS(:,end))));
fprintf('Hemispheres: %d\n', length(unique(ALL_PATS(:,end)*10 + ALL_PATS(:,end-1))));


%% -------------------------------------------------------------------------
% Convert to table
% -------------------------------------------------------------------------
TT_ALL_PATS = array2table(ALL_PATS, 'VariableNames', ...
    {'isOFF', ...
     'LowBeta_sit','LowBeta_stand','LowBeta_walk', ...
     'HighBeta_sit','HighBeta_stand','HighBeta_walk', ...
     'Gamma_sit','Gamma_stand','Gamma_walk', ...
     'hem','patientNum'});

TT_ALL_PATS = sortrows(TT_ALL_PATS, {'patientNum','hem'});

end

