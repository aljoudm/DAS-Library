function [WT, CT, FT] = crossAnalyse(ScDev, ScTest, C, role, mode, dets, poolKind)
%CROSSANALYSE  Counts of the cross-recording baseline study (CROSS_BASELINE_RULES.md sections 4-5).
%   [WT, CT, FT] = crossAnalyse(ScDev, ScTest, C, role, mode, dets)
%   ScDev  scores of the dev set (pools), ScTest the scores of the windows tested (= ScDev for role "dev"), role "dev" or "locked", mode "all" or "earlier".
%   WT one row per window and detector (score, position, distance to the path, threshold, pool size, correct ...), CT per detector and class, FT false alarms
%   on the matched and on the old quiet windows. Windows not kept (coverage rule) are left out of ALL detectors: a window counts only if kept for every detector.
arguments
    ScDev table
    ScTest table
    C struct
    role (1,1) string
    mode (1,1) string
    dets (1,:) string
    poolKind (1,1) string = "matched"     % "matched" (pre-registered) or "old" (addendum 1b)
end
M = C.M;  R = C.rec;
T = ScTest(ScTest.mode == mode & ismember(ScTest.detector, dets) & ScTest.set == role, :);
P = ScDev(ScDev.mode == mode & ismember(ScDev.detector, dets) & ScDev.kind == poolKind & ScDev.set == "dev", :);
% windows tested (event, matched, old) with R = own recording
T = T(T.testRec == T.rec, :);
% kept for all detectors
key = T.kind + "|" + string(T.window);
kp = groupsummary(table(key, T.kept), 'key', 'min', 'Var2');
keepSet = kp.key(kp.min_Var2 > 0);
T = T(ismember(key, keepSet), :);
rows = {};
for d = dets
    Td = T(T.detector == d, :);
    for i = 1:height(Td)
        r = Td.testRec(i);
        pool = P.score(P.detector == d & P.testRec == r & P.rec ~= r & P.kept);
        n = numel(pool);  q = sort(pool);
        if n == 0, thr = Inf; else, thr = q(min(n, ceil((n + 1) * 0.95))); end
        dP = NaN;  cls = "quiet";  cur = -1;  rn = R.name(Td.rec(i));
        if Td.kind(i) == "event"
            pz = M.pathZ{Td.window(i)};  if ~isempty(pz), dP = min(abs(pz - Td.position(i))); end
            cls = M.class(Td.window(i));  cur = M.curve(Td.window(i));
        end
        det = Td.score(i) > thr;  pr = mean(pool < Td.score(i)) + 0.5 * mean(pool == Td.score(i));  if n == 0, pr = NaN; end
        rows(end+1, :) = {role, mode, Td.kind(i), Td.window(i), rn, cls, cur, d, Td.score(i), Td.position(i), dP, thr, n, n < 20, det, det && dP <= 10, det && ~(dP <= 10), Td.filled(i), pr}; %#ok<AGROW>
    end
end
WT = cell2table(rows, 'VariableNames', {'role','mode','kind','window','recording','class','curve','detector','score','position','distPath','threshold','poolN','poolSmall','detected','correct','wrongPosition','filledChannels','poolRank'});
for v = ["role" "mode" "kind" "recording" "class" "detector"], WT.(v) = string(WT.(v)); end
% per class
rowsC = {};
E = WT(WT.kind == "event", :);
for d = dets
    Ed = E(E.detector == d, :);
    for c = [unique(Ed.class, 'stable').' "all"]
        if c == "all", s = Ed; else, s = Ed(Ed.class == c, :); end
        n = height(s);  kc = sum(s.correct);  kw = sum(s.wrongPosition);  ci = dasim.internal.wilson(kc, max(n, 1));
        rowsC(end+1, :) = {role, mode, d, c, n, kc, ci(1), ci(2), kw, n - kc - kw, mean(s.poolRank)}; %#ok<AGROW>
    end
end
CT = cell2table(rowsC, 'VariableNames', {'role','mode','detector','class','events','correct','lo','hi','wrongPosition','missed','AUC'});
CT.role = string(CT.role);  CT.mode = string(CT.mode);  CT.detector = string(CT.detector);  CT.class = string(CT.class);
rowsF = {};
for d = dets
    for kd = ["matched" "old"]
        Q = WT(WT.kind == kd & WT.detector == d, :);
        k = sum(Q.detected);  n = height(Q);  ci = dasim.internal.wilson(k, max(n, 1));
        rowsF(end+1, :) = {role, mode, d, kd, n, k, k / max(n, 1), ci(1), ci(2)}; %#ok<AGROW>
    end
end
FT = cell2table(rowsF, 'VariableNames', {'role','mode','detector','quietKind','windows','falseAlarms','rate','lo','hi'});
for v = ["role" "mode" "detector" "quietKind"], FT.(v) = string(FT.(v)); end
end
