function T = loadFeature(path, file, hemi)
    T = readtable(fullfile(path, file));
    T = T(string(T.Var2)==hemi,:);
    T = sortrows(T,3);
end