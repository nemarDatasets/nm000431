function cmatrix = extractCM(filename)

    txt = fileread(filename);
    startIdx = strfind(txt, 'Confusion Matrix');
    block = extractBetween(txt, startIdx, strlength(txt));

    lines = split(block{1}, newline);
    lines = lines(contains(lines, {'0.','REST','WALK'}) & ...
                  cellfun(@(c) any(isstrprop(c,'digit')), lines));

    cmatrix = [];
    for k = 1:length(lines)-2
        nums = regexp(lines{k}, '\d\.\d+', 'match');
        cmatrix = [cmatrix; str2double(nums)];
    end
end