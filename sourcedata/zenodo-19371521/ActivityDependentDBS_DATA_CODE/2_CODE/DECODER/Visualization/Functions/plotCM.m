function plotCM(path, name, subplotIdx, color, hemiLabel)

    cmatrix = extractCM(fullfile(path, "classifier_L", [name '.txt']));
    if contains(hemiLabel,'Right')
        cmatrix = extractCM(fullfile(path, "classifier_R", [name '.txt']));
    end

    subplot(subplotIdx)
    cm = confusionchart(round(cmatrix*100), {'REST','WALK'});
    cm.DiagonalColor = 'k';
    cm.OffDiagonalColor = 'k';
    cm.FontColor = color;

    cm.Normalization = 'row-normalized';
    F1 = computeF1(cm.NormalizedValues);

    cm.Title = ['CrossVal ' hemiLabel ' F1=' num2str(F1,3)];
end