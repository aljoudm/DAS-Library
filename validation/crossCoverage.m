function T = crossCoverage(root, outDir)
%CROSSCOVERAGE  Part 2, step 1 (labels only): quiet pieces per channel of every event window (CROSS_BASELINE_RULES.md section 1).
arguments
    root (1,1) string
    outDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
end
C = crossSetup(root);  M = C.M;  W = C.W;  R = C.rec;
ev = find(M.kind == "event");
rows = {};
for i = ev.'
    q0 = find(R.name == M.recording(i));  ch = W.c0(i):(W.c0(i) + 299);
    for mode = ["all" "earlier"]
        ok = R.day == R.day(q0) & (1:height(R)).' ~= q0;
        if mode == "earlier", ok = ok & R.stamp < R.stamp(q0); end
        cnt = zeros(1, 300);
        for q = find(ok).', cnt = cnt + sum(C.quiet{q}(ch, :), 2).'; end
        nLow = sum(cnt < 3);
        rows(end+1, :) = {i, M.recording(i), M.class(i), M.curve(i), M.role(i), W.c0(i), mode, nnz(ok), min(cnt), median(cnt), nLow, nLow <= 15}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'window','recording','class','curve','role','c0','mode','allowedRecordings','minPieces','medianPieces','channelsBelow3','kept'});
T.recording = string(T.recording);  T.class = string(T.class);  T.role = string(T.role);  T.mode = string(T.mode);
writetable(T, fullfile(outDir, 'cross_coverage_events.csv'));
% summary
for mode = ["all" "earlier"]
    t = T(T.mode == mode, :);
    fprintf('\n%s: kept %d of %d event windows\n', mode, sum(t.kept), height(t));
    g = groupsummary(t, {'role','class'}, 'sum', 'kept');  g.total = g.GroupCount;  disp(g(:, {'role','class','total','sum_kept'}));
end
m = C.matched;
fprintf('\nmatched quiet windows: %d (dev %d, locked %d)\n', height(m), sum(m.role == "dev"), sum(m.role == "locked"));
g = groupsummary(m, {'recording','role'});  disp(g);
writetable(g, fullfile(outDir, 'cross_matched_per_recording.csv'));
end
