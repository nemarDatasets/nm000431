function plotFeatures(path, name, color)

    gf_L = loadFeature(path, fullfile("classifier_L", [name '.txt']), "LEFT");
    gf_R = loadFeature(path, fullfile("classifier_R", [name '.txt']), "RIGHT");

    ax(1) = subplot(2,4,[1 2]);hold on
    stairs(gf_L.Var3, gf_L.Var1, 'LineWidth', 2, 'Color', color);
    title('Left Hem'); ylabel('Importance (%)'); xlabel('Frequency (Hz)');

    ax(2) = subplot(2,4,[3 4]);hold on
    stairs(gf_R.Var3, gf_R.Var1, 'LineWidth', 2, 'Color', color);
    title('Right Hem'); ylabel('Importance (%)'); xlabel('Frequency (Hz)');

    linkaxes(ax,'xy'); xlim([5 70]);
end