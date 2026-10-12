
%% Ext.Data Fig. 2b

% Features contribution for each decoders
% Considering Both Hem

% new_ID=[11,13,14,15,16,17,21,22,28,29,30,PD140,PD141,31,32];

LBeta=[10 20];
HBeta=[21 30];
Gamma=[31 60];
load(['DATA',filesep,'Frequency_contribution_decoders.mat'])

figure
G = [ones(1,size(T,1)) 2*ones(1,size(T,1)) 3*ones(1,size(T,1))];
x(1)=subplot(131),boxplot([T.("LBeta OFF")' T.("LBeta DBS")' T.("LBeta LDOPA")'],G...
    ,'Labels', {'OFF','DBS','LDOPA'}, 'Symbol', '',Notch='off')...
    ,title(['Low Beta = [',num2str(LBeta),'] Hz'])
for i=1:size(T,1)
    hold on,scatter(1,T.("LBeta OFF")(i),'filled','MarkerFaceColor','k','SizeData',10)
    hold on,scatter(2,T.("LBeta DBS")(i),'filled','MarkerFaceColor','k','SizeData',10)
    hold on,scatter(3,T.("LBeta LDOPA")(i),'filled','MarkerFaceColor','k','SizeData',10)
end
hold on,plot([1 2 3],[median(T.("LBeta OFF")) median(T.("LBeta DBS")) median(T.("LBeta LDOPA"))],Color='k',LineWidth=2)
ylabel('Importance (%)'),xlabel('Condition')

x(2)=subplot(132),boxplot([T.("HBeta OFF")' T.("HBeta DBS")' T.("HBeta LDOPA")'],G...
    ,'Labels', {'OFF','DBS','LDOPA'}, 'Symbol', '',Notch='off')...
    ,title(['High Beta = [',num2str(HBeta),'] Hz'])
for i=1:size(T,1)
    hold on,scatter(1,T.("HBeta OFF")(i),'filled','MarkerFaceColor','k','SizeData',10)
    hold on,scatter(2,T.("HBeta DBS")(i),'filled','MarkerFaceColor','k','SizeData',10)
    hold on,scatter(3,T.("HBeta LDOPA")(i),'filled','MarkerFaceColor','k','SizeData',10)
end
hold on,plot([1 2 3],[median(T.("HBeta OFF")) median(T.("HBeta DBS")) median(T.("HBeta LDOPA"))],Color='k',LineWidth=2)
ylabel('Importance (%)'),xlabel('Condition')

x(3)=subplot(133),boxplot([T.("Gamma OFF")' T.("Gamma DBS")' T.("Gamma LDOPA")'],G...
    ,'Labels', {'OFF','DBS','LDOPA'}, 'Symbol', '',Notch='off')...
    ,title(['Gamma = [',num2str(Gamma),'] Hz'])
for i=1:size(T,1)
    hold on,scatter(1,T.("Gamma OFF")(i),'filled','MarkerFaceColor','k','SizeData',10)
    hold on,scatter(2,T.("Gamma DBS")(i),'filled','MarkerFaceColor','k','SizeData',10)
    hold on,scatter(3,T.("Gamma LDOPA")(i),'filled','MarkerFaceColor','k','SizeData',10)
end
hold on,plot([1 2 3],[median(T.("Gamma OFF")) median(T.("Gamma DBS")) median(T.("Gamma LDOPA"))],Color='k',LineWidth=2)
ylabel('Importance (%)'),xlabel('Condition')
linkaxes(x,'y')