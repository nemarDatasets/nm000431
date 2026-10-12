%% ========================================================================
% PLOT TIMELINES AND DAILY AVERAGES (LFP + STIMULATION)
% ========================================================================
%
% PURPOSE
% ------------------------------------------------------------------------
% This script processes longitudinal LFP recordings (timeline mode) acquired with the
% sensing-enabled DBS system and visualizes:
%
%
% INPUT DATA
% ------------------------------------------------------------------------
% The script loads all '*Timeline.mat' files in the specified folder.
% Each file is expected to contain:
%
%   Timeline:
%       .data.LHem / .data.RHem
%           - LFP           : bandpower time series
%           - Ampli_mA      : stimulation amplitude
%           - Date / Time   : timestamps
%
%   eventLogs:
%       - logs             : event markers (e.g. group changes)
%       - allDates         : timestamps of events
%
%   Groups_init:
%       - DBS configuration per group
%       - sensing frequencies
%       - adaptive DBS thresholds (LFP + amplitude limits)
%
%
% PROCESSING STEPS
% ------------------------------------------------------------------------
%
% 1) TIMELINE VISUALIZATION
%    - Plot LFP bandpower (cyan = left, red = right)
%    - Plot stimulation amplitude below
%    - Mark transitions between days
%    - Overlay group-change events from logs
%    - Overlay adaptive DBS thresholds when available
%
%
% 2) EXTRACTION OF aDBS PARAMETERS
%    - Identify active DBS group
%    - Extract:
%         • sensing frequencies
%         • LFP thresholds (lower / upper)
%         • amplitude limits (min / max)
%    - These are used for interpretation and overlay on plots
%
%
% 3) DAILY NORMALIZATION AND AVERAGING
%    - Identify full days using midnight timestamps
%    - Segment data into individual days
%    - Each day is resampled to a fixed length:
%         • LFP: 48 samples (≈ 30 min resolution over 24h)
%         • Stimulation: 240 samples (higher resolution)
%
%    NOTE:
%    This temporal normalization allows averaging across days with
%    different durations or sampling densities, but introduces a mild
%    temporal warping (assumes comparable daily structure).
%
%
% 4) GROUP-LEVEL DAILY PROFILES
%    - Compute median ± SEM across days
%    - Plot:
%         • LFP daily profile
%         • Stimulation daily profile
%    - Overlay adaptive DBS thresholds
%
%
% OUTPUT
% ------------------------------------------------------------------------
% Figure 101:
%    - Continuous timeline (LFP + stimulation)
%
% Figure 10:
%    - Median daily profiles (LFP + stimulation)
%

%% ========================================================================

path_LFP = 'DATA_P4/';
files = dir(fullfile(path_LFP, '*Timeline.mat'));

for iFile = 1:length(files)
    
    % Skip hidden/system files
    if strcmp(files(iFile).name(1), '.')
        continue
    end
    
    %% --- LOAD DATA
    load(fullfile(path_LFP, files(iFile).name))   % loads Timeline, eventLogs, Groups_init
    
    fprintf('\nProcessing %s\n', files(iFile).name);
    fprintf('- Date start: %s\n', datestr(Timeline.allDates(1)))
    fprintf('- Date end: %s\n', datestr(Timeline.allDates(end)))
    
    %% ====================================================================
    % 1) TIMELINE PLOT (LFP + STIMULATION)
    % ====================================================================
    
    figure(101); clf;
    set(gcf,'position',[126 64 1240 699],'color','w')
    
    % --- LFP timeline
    ax(1) = subplot(2,1,1); hold on; box on
    
    if isfield(Timeline.data,'LHem')
        stairs(Timeline.data.LHem.LFP, 'c-')
        all_dates = Timeline.data.LHem.Date;
    end
    if isfield(Timeline.data,'RHem')
        stairs(Timeline.data.RHem.LFP, 'r-')
        all_dates = Timeline.data.RHem.Date;
    end
    
    ylabel('Band-power','fontsize',14);
    
    % --- Mark day transitions
    idx_dayChange = find(diff(all_dates) > 0);
    for k = 1:length(idx_dayChange)
        xline(idx_dayChange(k), 'k', 'linewidth', 2);
    end
    
    % X ticks (downsample for readability)
    step = round(length(Timeline.allDates)/50);
    set(gca,'xtick',1:step:length(Timeline.allDates),'xticklabel',[])
    
    
    % --- Stimulation amplitude
    ax(2) = subplot(2,1,2); hold on; box on
    
    if isfield(Timeline.data,'LHem')
        stairs(Timeline.data.LHem.Ampli_mA, 'c-', 'linewidth',2)
    end
    if isfield(Timeline.data,'RHem')
        stairs(Timeline.data.RHem.Ampli_mA, 'r-', 'linewidth',2)
    end
    
    for k = 1:length(idx_dayChange)
        xline(idx_dayChange(k), 'k', 'linewidth', 2);
    end
    
    set(gca,'xtick',1:step:length(Timeline.allDates),...
        'xticklabel',char(Timeline.allDates(1:step:end)))
    


    xtickangle(45); 
    ylabel('Amplitude (mA)','fontsize',14)
    xlabel('Time','fontsize',14)
    
    linkaxes(ax,'x');
    set(gca,'ylim',[0 4]); 

    
    %% ====================================================================
    % 2) EXTRACT aDBS PARAMETERS (ACTIVE GROUP ONLY)
    % ====================================================================
    
    groups_fn = fieldnames(Groups_init);
    
    for ig = 1:length(groups_fn)
        G = Groups_init.(groups_fn{ig});
        
        if G.ActiveGroup ~= 1
            continue
        end
        
        % Sensing frequencies
        sense_freqs = [G.electsSense.L.sensing_frequency, ...
                       G.electsSense.R.sensing_frequency];
        
        % LFP thresholds
        if isfield(G.electsSense.L,'LowerLfpThreshold')
            aDBS_lower = [G.electsSense.L.LowerLfpThreshold, ...
                          G.electsSense.R.LowerLfpThreshold];
            aDBS_upper = [G.electsSense.L.UpperLfpThreshold, ...
                          G.electsSense.R.UpperLfpThreshold];
        end
        
        % Amplitude limits
        if isfield(G.electsSense.L,'aDBS_UpperLimitInMilliAmps')
            aDBS_max = [G.electsSense.L.aDBS_UpperLimitInMilliAmps, ...
                        G.electsSense.R.aDBS_UpperLimitInMilliAmps];
            aDBS_min = [G.electsSense.L.aDBS_LowerLimitInMilliAmps, ...
                        G.electsSense.R.aDBS_LowerLimitInMilliAmps];
        end
    end
    
    % Overlay thresholds on plots
    subplot(2,1,1)
    yline(aDBS_lower(1),'c'); yline(aDBS_upper(1),'c','linewidth',2)
    yline(aDBS_lower(2),'r'); yline(aDBS_upper(2),'r','linewidth',2)
    
    title(sprintf('L: %.1f Hz - R: %.1f Hz', sense_freqs(1), sense_freqs(2)),'fontsize',16)
    
    subplot(2,1,2)
    yline(aDBS_max(1),'c'); yline(aDBS_min(1),'c')
    yline(aDBS_max(2),'r'); yline(aDBS_min(2),'r')
    
    
    %% ====================================================================
    % 3) DAILY AVERAGES (NORMALIZED TO 24h)
    % ====================================================================


    % --- Identify full valid days based on midnight timestamps
    hh = hour(Timeline.allDates);                    % Extract hour of each timestamp
    idx_midnight = find(hh == 0);                    % Indices corresponding to midnight samples

    % Detect discontinuities between consecutive midnights (missing days / gaps)
    idx_first = find(diff(idx_midnight) > 1) + 1;

    % Define start and end indices for each continuous full day
    idx_start_day = idx_midnight([1; idx_first]);    % Start of each valid day
    idx_end_day   = idx_midnight(idx_first) - 1;     % End of each valid day (just before next midnight)

    % Remove last incomplete day (no corresponding end)
    idx_start_day = idx_start_day(1:end-1);

    % Display actual datetime ranges of extracted days (for sanity check)
    [Timeline.allDates(idx_start_day), Timeline.allDates(idx_end_day)];


    % --- Define time window of interest (not applied below, only reported)
    dt_lower = datetime(2022, 12, 19, 0,0,0);
    dt_upper = datetime(2023, 12, 20, 0,0,0);

    % Logical index of samples within selected time range
    idx_inbetween = isbetween(Timeline.allDates, dt_lower, dt_upper);

    % Display number of samples considered vs total
    disp([' *** Considered: ', num2str(length(idx_inbetween)), ...
        ' / ', num2str(length(Timeline.allDates))] );


    % --- Initialize storage for daily-resampled signals
    POW_R = []; POW_L = [];      % LFP bandpower (Right / Left)
    STIM_R = []; STIM_L = [];    % Stimulation amplitude (Right / Left)


    % --- Loop over each detected full day
    for iu = 1:length(idx_start_day)

        % Extract indices corresponding to current day using datetime matching
        % (robust to irregular sampling or missing points)
        part = find(Timeline.allDates >= Timeline.allDates(idx_start_day(iu)), 1) : ...
            find(Timeline.allDates >= Timeline.allDates(idx_end_day(iu)), 1);

        % --- Right hemisphere
        if isfield(Timeline.data,'RHem')

            % Resample LFP to fixed length (48 points → ~30 min resolution over 24h)
            POW_R = [POW_R; interp1(part, Timeline.data.RHem.LFP(part), ...
                linspace(part(1), part(end), 48))];

            % Resample stimulation amplitude (higher temporal resolution: 240 points)
            STIM_R = [STIM_R; interp1(part, Timeline.data.RHem.Ampli_mA(part), ...
                linspace(part(1), part(end), 240))];
        end

        % --- Left hemisphere
        if isfield(Timeline.data,'LHem')

            POW_L = [POW_L; interp1(part, Timeline.data.LHem.LFP(part), ...
                linspace(part(1), part(end), 48))];

            STIM_L = [STIM_L; interp1(part, Timeline.data.LHem.Ampli_mA(part), ...
                linspace(part(1), part(end), 240))];
        end
    end

    %% --- Plot daily averages
    
    figure(10); clf;
    set(gcf,'color','w','position',[637 130 514 834])
    
    % --- LFP
    subplot(3,1,[1 2]); hold on
    
    plot(nanmedian(POW_R),'r','linewidth',2)
    plot(nanmedian(POW_R) + nanstd(POW_R)./sqrt(size(POW_R,1)),'r')
    plot(nanmedian(POW_R) - nanstd(POW_R)./sqrt(size(POW_R,1)),'r')
    
    plot(nanmedian(POW_L),'c','linewidth',2)
    plot(nanmedian(POW_L) + nanstd(POW_L)./sqrt(size(POW_L,1)),'c')
    plot(nanmedian(POW_L) - nanstd(POW_L)./sqrt(size(POW_L,1)),'c')
    
    grid on
    set(gca,'xtick',1:10:480,'xticklabel',[2:24 1 2])
    xlabel('Corrected time (h)')
    
    yline(aDBS_lower(1),'c'); yline(aDBS_upper(1),'c')
    yline(aDBS_lower(2),'r'); yline(aDBS_upper(2),'r')
    
    title(sprintf('Frequencies monitored - L: %.1f Hz - R: %.1f Hz', sense_freqs(1), sense_freqs(2)),'fontsize',16)
    
    
    % --- STIMULATION
    subplot(3,1,3); hold on
    
    plot(nanmedian(STIM_R),'r','linewidth',2)
    plot(nanmedian(STIM_R) + nanstd(STIM_R)./sqrt(size(STIM_R,1)),'r')
    plot(nanmedian(STIM_R) - nanstd(STIM_R)./sqrt(size(STIM_R,1)),'r')
    
    plot(nanmedian(STIM_L),'c','linewidth',2)
    plot(nanmedian(STIM_L) + nanstd(STIM_L)./sqrt(size(STIM_L,1)),'c')
    plot(nanmedian(STIM_L) - nanstd(STIM_L)./sqrt(size(STIM_L,1)),'c')
    
    yline(aDBS_max(1),'c'); yline(aDBS_min(1),'c')
    yline(aDBS_max(2),'r'); yline(aDBS_min(2),'r')
    
    
    %% --- Pause between files
    disp('Paused'); pause
    
end