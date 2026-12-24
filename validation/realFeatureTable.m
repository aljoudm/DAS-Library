function R = realFeatureTable(root, className, cacheDir)
%REALFEATURETABLE  Features of all events of one class of the Brno dataset (cached in cacheDir).
%   R = realFeatureTable(root, "walking", cacheDir)   table: one row per event, with role and the features.
cacheFile = fullfile(cacheDir, "real_" + className + ".mat");
if isfile(cacheFile)
    R = load(cacheFile).R;  return
end
T = brnoEvents(root);
T = T(T.class == className, :);
bursts = className ~= "vehicle";
rows = cell(height(T), 1);
for i = 1:height(T)
    fprintf('  %s %s curve %d ...\n', className, T.recording(i), T.curve(i));
    [F, S] = realEventFeatures(T(i, :), bursts);
    F.recording = T.recording(i);  F.role = T.role(i);  F.curve = T.curve(i);
    F.rows = T.ymax(i) - T.ymin(i) + 1;  F.nChanSpan = T.xmax(i) - T.xmin(i) + 1;
    rows{i} = rmfield(F, {'burstTimes'});
    if i == 1, S1 = S; end %#ok<NASGU>
end
R = rows;
save(cacheFile, 'R');
end
