%% ========================================================================
% Compare decoding performance: Laboratory vs Outside conditions
% -------------------------------------------------------------------------
% This script evaluates whether decoding performance (wF1 score)
% differs between controlled laboratory conditions and real-world
% (out-of-lab) recordings for the same participants.
%
% Analysis:
%   - Paired comparison (same participants)
%   - Visualization: boxplot + individual trajectories
%   - Statistics: Wilcoxon signed-rank test
%
% --> Extended Data Fig. 6c
% ========================================================================

clc; clear; close all

%% --- Define data path and participants
Path   = ['DATA', filesep, 'PD'];
new_ID = [15,16,17,21,22,25,27];

fprintf('N = %d participants\n', length(new_ID));

%% --- Load decoding performance (wF1 scores)

wF1_lab = nan(1,length(new_ID));
wF1_out = nan(1,length(new_ID));

for i = 1:length(new_ID)

    % --- Load performance in laboratory (trained/tested ON)
    F1_lab = load([Path, num2str(new_ID(i)), filesep, 'wF1_ON.mat']);
    
    % --- Load performance outside laboratory (same decoder)
    F1_out = load([Path, num2str(new_ID(i)), filesep, 'wF1_ON_out.mat']);
    
    % --- Store values
    wF1_lab(i) = F1_lab.wF1;
    wF1_out(i) = F1_out.wF1;
end


%% ========================================================================
% Plot: Lab vs Outside performance
% ========================================================================

figure; hold on

% Group labels for boxplot
G = [ones(1,length(wF1_lab)), 2*ones(1,length(wF1_out))];

% Boxplot comparison
boxplot([wF1_lab, wF1_out], G, ...
    'Labels', {'Lab','Outside'}, ...
    'Symbol','', 'Notch','off')

ylim([0 1])
title('Decoding performance: Lab vs Outside','fontsize',16)

% Chance level (3 classes)
yline(0.33, '--k')

ylabel('wF1')
xlabel('Condition')

% Overlay individual paired data
for i = 1:length(new_ID)
    plot([1 2], [wF1_lab(i), wF1_out(i)], 'k-', 'LineWidth', 0.5)
    scatter([1 2], [wF1_lab(i), wF1_out(i)], ...
        'filled', 'MarkerFaceColor','k')
end


%% ========================================================================
% Statistics: paired Wilcoxon signed-rank test
% ========================================================================

% Remove NaNs (safety)
valid = ~isnan(wF1_lab) & ~isnan(wF1_out);

[p, ~, stats] = signrank(wF1_lab(valid), wF1_out(valid));

% Display results
fprintf('\n=== LAB vs OUTSIDE ===\n');
fprintf('Wilcoxon signed-rank test: W = %d, p = %.4f\n', ...
    stats.signedrank, p);