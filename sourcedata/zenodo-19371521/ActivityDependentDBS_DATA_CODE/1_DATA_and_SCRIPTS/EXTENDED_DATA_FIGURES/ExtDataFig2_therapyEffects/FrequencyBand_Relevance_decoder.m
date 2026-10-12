%% Spectral feature contribution to locomotor decoding

% This section quantifies and visualizes the relative contribution of
% features with each frequency bands (low beta, high beta, and gamma) to the 
% decoding of locomotor activities under different therapeutic conditions 
% (OFF, DBS, L-DOPA).
% 
% Contributions are computed across both hemispheres and expressed as
% percentage importance values derived from the decoding models.
%
% --> Ext. Data Fig. 2b

% Define frequency bands of interest (Hz) -- use canonical definitions
LBeta = [10 20];   % Low beta band
HBeta = [21 30];   % High beta band
Gamma = [31 60];   % Gamma band

% Load feature importance values (table T)
% Each column corresponds to a frequency band and condition (e.g., "LBeta OFF")
load(['DATA',filesep,'Frequency_contribution_decoders.mat'])

figure

% Grouping variable for boxplots (OFF = 1, DBS = 2, L-DOPA = 3)
G = [ones(1,size(T,1)) 2*ones(1,size(T,1)) 3*ones(1,size(T,1))];

%% Low beta band contribution
x(1) = subplot(131);

% Boxplot of feature importance across conditions
boxplot([T.("LBeta OFF")' T.("LBeta DBS")' T.("LBeta LDOPA")'], G, ...
    'Labels', {'OFF','DBS','LDOPA'}, 'Symbol', '', Notch='off')

title(['Low Beta = [',num2str(LBeta),'] Hz'])

% Overlay individual participant data points
for i = 1:size(T,1)
    hold on
    scatter(1, T.("LBeta OFF")(i), 'filled','MarkerFaceColor','k','SizeData',10)
    scatter(2, T.("LBeta DBS")(i), 'filled','MarkerFaceColor','k','SizeData',10)
    scatter(3, T.("LBeta LDOPA")(i), 'filled','MarkerFaceColor','k','SizeData',10)
end

% Overlay median trend across conditions
hold on
plot([1 2 3], ...
    [median(T.("LBeta OFF")) median(T.("LBeta DBS")) median(T.("LBeta LDOPA"))], ...
    Color='k', LineWidth=2)

ylabel('Importance (%)')
xlabel('Condition')

%% High beta band contribution
x(2) = subplot(132);

boxplot([T.("HBeta OFF")' T.("HBeta DBS")' T.("HBeta LDOPA")'], G, ...
    'Labels', {'OFF','DBS','LDOPA'}, 'Symbol', '', Notch='off')

title(['High Beta = [',num2str(HBeta),'] Hz'])

% Overlay individual data points
for i = 1:size(T,1)
    hold on
    scatter(1, T.("HBeta OFF")(i), 'filled','MarkerFaceColor','k','SizeData',10)
    scatter(2, T.("HBeta DBS")(i), 'filled','MarkerFaceColor','k','SizeData',10)
    scatter(3, T.("HBeta LDOPA")(i), 'filled','MarkerFaceColor','k','SizeData',10)
end

% Overlay median trend
hold on
plot([1 2 3], ...
    [median(T.("HBeta OFF")) median(T.("HBeta DBS")) median(T.("HBeta LDOPA"))], ...
    Color='k', LineWidth=2)

ylabel('Importance (%)')
xlabel('Condition')

%% Gamma band contribution
x(3) = subplot(133);

boxplot([T.("Gamma OFF")' T.("Gamma DBS")' T.("Gamma LDOPA")'], G, ...
    'Labels', {'OFF','DBS','LDOPA'}, 'Symbol', '', Notch='off')

title(['Gamma = [',num2str(Gamma),'] Hz'])

% Overlay individual data points
for i = 1:size(T,1)
    hold on
    scatter(1, T.("Gamma OFF")(i), 'filled','MarkerFaceColor','k','SizeData',10)
    scatter(2, T.("Gamma DBS")(i), 'filled','MarkerFaceColor','k','SizeData',10)
    scatter(3, T.("Gamma LDOPA")(i), 'filled','MarkerFaceColor','k','SizeData',10)
end

% Overlay median trend
hold on
plot([1 2 3], ...
    [median(T.("Gamma OFF")) median(T.("Gamma DBS")) median(T.("Gamma LDOPA"))], ...
    Color='k', LineWidth=2)

ylabel('Importance (%)')
xlabel('Condition')

%% Link y-axes across subplots for direct comparison
linkaxes(x,'y')