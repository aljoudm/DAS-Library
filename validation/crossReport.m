function crossReport(root, stage, opts)
%CROSSREPORT  Tables of the cross-recording baseline study (CROSS_BASELINE_RULES.md). Stages (run in this order):
%   "dev"       part 2 (v0, B, v0+Base, B+Base), part 3 (bands) and part 4 (line) on the dev events; mode all and earlier. Writes results/cross_*_dev_*.csv
%   "locked2"   part 2 on the locked events (scores of tag p2 for locked windows; run crossScore(Set="locked", Tag="p2", Detectors=4 detectors) ONCE first)
%   "locked3"   part 3: the chosen band only (tag p3);  "locked4": part 4 line (tag p4)
arguments
    root (1,1) string
    stage (1,1) string
    opts.Dir (1,1) string = fullfile(tempdir, 'cross_baseline')
    opts.OutDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
    opts.Band (1,1) string = ""                % locked3: the chosen band name, e.g. "B+Base(2-200)"
end
C = crossSetup(root);
ScDev = load(fullfile(opts.Dir, 'scores_dev_p2.mat')).Sc;
d2 = ["v0" "B" "v0+Base" "B+Base"];  d3 = ["B+Base" "B+Base(2-200)" "B+Base(8-60)"];  d4 = ["B+Base" "Line+Base"];
switch stage
    case "dev",     role = "dev";     ScT = ScDev;
    case "locked2", role = "locked";  ScT = load(fullfile(opts.Dir, 'scores_locked_p2.mat')).Sc;  d3 = [];  d4 = [];
    case "locked3", role = "locked";  ScT = load(fullfile(opts.Dir, 'scores_locked_p3.mat')).Sc;  d2 = [];  d3 = ["B+Base" opts.Band];  d4 = [];
    case "locked4", role = "locked";  ScT = load(fullfile(opts.Dir, 'scores_locked_p4.mat')).Sc;  S2 = load(fullfile(opts.Dir, 'scores_locked_p2.mat')).Sc;  ScT = [S2(S2.detector == "B+Base", :); ScT];  d2 = [];  d3 = [];
    otherwise, error('crossReport:stage', 'Unknown stage.');
end
for pk = ["matched" "old"]
for mode = ["all" "earlier"]
    for part = ["p2" "p3" "p4"]
        dets = eval("d" + extractAfter(part, "p"));
        if isempty(dets), continue, end
        if part == "p3" && stage == "locked3", dets = d3; end
        [WT, CT, FT] = crossAnalyse(ScDev, ScT, C, role, mode, unique(dets, 'stable'), pk);
        tag = lower(stage) + "_" + part + "_" + mode;  if pk == "old", tag = tag + "_oldpool"; end
        writetable(WT, fullfile(opts.OutDir, "cross_windows_" + tag + ".csv"));
        writetable(CT, fullfile(opts.OutDir, "cross_byclass_" + tag + ".csv"));
        writetable(FT, fullfile(opts.OutDir, "cross_falsealarms_" + tag + ".csv"));
        fprintf('\n===== %s, %s, mode %s, pool %s =====\n', stage, part, mode, pk);
        disp(CT(CT.class == "all" | ismember(CT.class, ["walking" "running" "vehicle" "fence" "construction"]), :));  disp(FT);
        % McNemar of the pairs of this part
        E = WT(WT.kind == "event", :);
        if part == "p2", pairs = ["B+Base" "B"; "v0+Base" "v0"]; elseif part == "p3", pairs = [dets(2:end).' repmat("B+Base", numel(dets) - 1, 1)]; else, pairs = ["Line+Base" "B+Base"]; end
        for k = 1:size(pairs, 1)
            a = E(E.detector == pairs(k, 1), :);  b = E(E.detector == pairs(k, 2), :);
            [~, ia, ib] = intersect(a.window, b.window);
            [p, nb, nc] = mcnemarExact(a.correct(ia), b.correct(ib));
            fa = FT(FT.detector == pairs(k, 1) & FT.quietKind == pk, :);  fb = FT(FT.detector == pairs(k, 2) & FT.quietKind == pk, :);
            fprintf('McNemar %s vs %s: %d events, only first correct %d, only second %d, p = %.4f; matched false alarms %d/%d against %d/%d\n', pairs(k, 1), pairs(k, 2), numel(ia), nb, nc, p, fa.falseAlarms, fa.windows, fb.falseAlarms, fb.windows);
        end
    end
end
end
end
