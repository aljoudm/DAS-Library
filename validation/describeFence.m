function D = describeFence(root)
%DESCRIBEFENCE  Description only (no comparison with our ranges, no tuning) of the fence recordings of the Brno dataset.
%   D = describeFence(root)
%   The label "fence" holds fence climbing AND knocking on fences (Tomasov et al. 2025). The 12 short events (0.3-0.5 s each) of
%   fence_2023-04-17 are treated as "fence impacts"; the two long events (plot_, kopani_plot_) are described separately.
%   Output: table, one row per event, with the same features as for the other classes.
T = brnoEvents(root);  T = T(T.class == "fence", :);
rows = cell(height(T), 1);
for i = 1:height(T)
    try
        [F, ~] = realEventFeatures(T(i, :), false);
        F.ok = true;
    catch err
        F = struct('ok', false, 'peakHz', NaN, 'centroid', NaN, 'slope', NaN, 'tau', NaN, 'passage', NaN, 'width', NaN, 'passageLen', NaN, 'score', NaN, 'cstar', NaN);
        warning('describeFence:skip', '%s curve %d: %s', T.recording(i), T.curve(i), err.message);
    end
    rows{i} = {T.recording(i), T.curve(i), T.ymax(i) - T.ymin(i) + 1, T.xmax(i) - T.xmin(i) + 1, F.ok, F.peakHz, F.centroid, F.slope, F.passageLen, F.passage, F.width, F.score};
end
D = cell2table(vertcat(rows{:}), 'VariableNames', {'recording','curve','rows','channels','ok','peakHz','centroid','slope','passageLen','passage','width','score'});
D.recording = string(D.recording);
end
