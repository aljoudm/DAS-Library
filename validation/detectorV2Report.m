function [T, Q, Th] = detectorV2Report(M, S, mode, opts)
%DETECTORV2REPORT  Counts per variant and threshold rule. Rules: DETECTOR_V2_RULES.md.
%   mode "dev":    events = dev event windows; thresholds from the dev quiet windows of the OTHER recordings (leave-one-recording-out).
%   mode "locked": events = locked event windows; ONE threshold per variant from all dev quiet windows; quiet = the locked quiet windows.
%   T: one row per variant x rule x class (+ "all"); Q: false alarms; Th: thresholds.
arguments
    M table
    S table
    mode (1,1) string
    opts.Target (1,1) double = 0.05
    opts.Tolerance (1,1) double = 10
end
rules = ["Q" "R"];  vars = unique(S.variant, 'stable').';
if mode == "dev", roleOf = "dev"; else, roleOf = "locked"; end
rowsT = {};  rowsQ = {};
for v = vars
    Sv = S(S.variant == v, :);  Sv = Sv(:, {'window','score','position','distPath','distMid'});
    X = [M(Sv.window, {'kind','class','recording','role'}) Sv];
    for rule = rules
        thr = nan(height(X), 1);
        for r = unique(X.recording(X.role == roleOf)).'
            if mode == "dev", pool = X.score(X.kind == "quiet" & X.role == "dev" & X.recording ~= r);
            else, pool = X.score(X.kind == "quiet" & X.role == "dev"); end
            thr(X.recording == r) = pickThreshold(pool, rule, opts.Target);
        end
        X.thr = thr;  X.det = X.score > thr;
        X.correct = X.det & X.distPath <= opts.Tolerance;  X.wrong = X.det & ~(X.distPath <= opts.Tolerance);
        Xr = X(X.role == roleOf, :);
        E = Xr(Xr.kind == "event", :);  Qw = Xr(Xr.kind == "quiet", :);
        for c = [unique(E.class, 'stable').' "all"]
            if c == "all", s = E; else, s = E(E.class == c, :); end
            n = height(s);  kc = sum(s.correct);  kw = sum(s.wrong);  km = sum(~s.det);
            ci = dasim.internal.wilson(kc, n);
            qs = Qw.score;  au = 0;
            for i = 1:n, au = au + mean(s.score(i) > qs) + 0.5 * mean(s.score(i) == qs); end
            rowsT(end+1, :) = {v, rule, c, n, kc, ci(1), ci(2), kw, km, au / max(n, 1), median(s.distPath(s.correct), 'omitnan')}; %#ok<AGROW>
        end
        k = sum(Qw.det);  ci = dasim.internal.wilson(k, height(Qw));
        rowsQ(end+1, :) = {v, rule, height(Qw), k, k / height(Qw), ci(1), ci(2)}; %#ok<AGROW>
    end
end
T = cell2table(rowsT, 'VariableNames', {'variant','rule','class','n','correct','correctLo','correctHi','wrongPosition','missed','AUC','posErrMedian_m'});
Q = cell2table(rowsQ, 'VariableNames', {'variant','rule','quietWindows','falseAlarms','rate','lo','hi'});
for t = {T, Q}, end
Th = [];
end

function thr = pickThreshold(pool, rule, p)
n = numel(pool);
if rule == "Q", q = sort(pool);  thr = q(min(n, ceil((n + 1) * (1 - p))));
else, thr = dasim.internal.robustThreshold(pool, p); end
end
