%% ========================================================================
% Compare DBS classifier performance and modular decoding framework under
% DBS amplitude changes
% -------------------------------------------------------------------------
% This script evaluates:
%   1) DBS selector performance:
%       - Probability of correctly identifying stimulation state
%       - Low vs High stimulation conditions
%
%   2) Decoder performance on alternating DBS:
%       - Low-DBS trained decoder
%       - High-DBS trained decoder
%       - Modular (adaptive) decoder
%
% Outputs:
%   - Probability distributions (selector performance)
%   - wF1 score comparisons across decoders
%   - Individual participant trajectories
%
% Key question:
%   Does a modular decoding framework improve robustness across
%   fluctuating DBS conditions compared to single-condition decoders?
% 
% No statistical analysis are performed, given the limited sample size.
% 
% --> Fig. 4i
% ========================================================================


%% --- Initial setup
Path = ['DATA', filesep, 'PD'];

% Participants included in DBS selector analysis
new_ID = [21, 22, 23, 24];


%% ========================================================================
% Load data: selector probabilities and decoder performance
% ========================================================================
for i = 1:length(new_ID)

    % --- Load selector probabilities
    % Probability of predicting LOW/HIGH stimulation
    Prob_low  = load([Path, num2str(new_ID(i)), filesep, ...
        'DBS Selector', filesep, 'probs_low.mat']);   % tested during LOW stim
    
    Prob_high = load([Path, num2str(new_ID(i)), filesep, ...
        'DBS Selector', filesep, 'probs_high.mat']);  % tested during HIGH stim

    % --- Load decoder performance (wF1 scores)
    aDBS   = load([Path, num2str(new_ID(i)), filesep, ...
        'DBS Selector', filesep, 'wF1_aDBS.mat']);    % modular framework
    
    DBS    = load([Path, num2str(new_ID(i)), filesep, ...
        'DBS Selector', filesep, 'wF1_DBS.mat']);     % trained on HIGH DBS
    
    lowDBS = load([Path, num2str(new_ID(i)), filesep, ...
        'DBS Selector', filesep, 'wF1_lowDBS.mat']);  % trained on LOW DBS

    % --- Store results
    Perf_low(i,:)  = Prob_low.median_probs_low;     % [P(low), P(high)] during LOW
    Perf_high(i,:) = Prob_high.median_probs_high;   % [P(low), P(high)] during HIGH

    wF1_aDBS(i)   = aDBS.wF1;
    wF1_DBS(i)    = DBS.wF1;
    wF1_lowDBS(i) = lowDBS.wF1;
end


%% ========================================================================
% 1) DBS SELECTOR PERFORMANCE (probabilities)
% ========================================================================
figure('Name','Selector DBS'); hold on

% Boxplot: probability of predicting LOW vs HIGH stimulation
boxplot([Perf_low(:,1) Perf_low(:,2) Perf_high(:,1) Perf_high(:,2)], ...
    'Labels', {'Low if Low','High if Low','Low if High','High if High'}, ...
    'Symbol','', 'Notch','off')

title('DBS Selector Probabilities')
xline([2.5])   % separates LOW vs HIGH stimulation conditions

% Overlay individual participant data
for i = 1:length(new_ID)
    scatter([1 2], Perf_low(i,:),  'filled', 'MarkerFaceColor','k')
    scatter([3 4], Perf_high(i,:), 'filled', 'MarkerFaceColor','k')
end


%% ========================================================================
% 2) DECODER PERFORMANCE COMPARISON (wF1 scores)
% ========================================================================
figure; hold on

% Compare:
%   Low-only decoder
%   High-only decoder
%   Modular decoder
boxplot([wF1_lowDBS' wF1_DBS' wF1_aDBS'], ...
    'Labels', {'Low','High','Modular'}, ...
    'Symbol','', 'Notch','off')

ylim([0 1])
title('Decoder Performance on DBS amplitude toggling')

% Chance level (3 classes)
yline(0.33, '--k')

ylabel('wF1')
xlabel('Decoder type')

% Overlay individual trajectories (paired comparison)
for i = 1:length(new_ID)
    plot([1 2 3], [wF1_lowDBS(i) wF1_DBS(i) wF1_aDBS(i)], 'k')
    scatter([1 2 3], [wF1_lowDBS(i) wF1_DBS(i) wF1_aDBS(i)], ...
        'filled', 'MarkerFaceColor','k')
end

