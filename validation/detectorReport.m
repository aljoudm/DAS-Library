function [T, Q] = detectorReport(W, opts)
%DETECTORREPORT  Thresholds (leave-one-recording-out, from quiet windows) and counts per class with 95 % Wilson intervals. Rules: DETECTOR_RULES.md.
%   [T, Q] = detectorReport(W)    T: one row per class (+ "all events"); Q: the false-alarm row.
arguments
    W table
    opts.Target (1,1) double = 0.05
    opts.Tolerance (1,1) double = 10
end
recs = unique(W.recording, 'stable');
thr = nan(height(W), 1);
for r = recs.'
    q = W.score(W.kind == "quiet" & W.recording ~= r);  q = sort(q);  n = numel(q);
    k = ceil((n + 1) * (1 - opts.Target));  k = min(k, n);
    thr(W.recording == r) = q(k);
end
W.threshold = thr;
W.detected = W.score > W.threshold;
W.correct = W.detected & W.distPath <= opts.Tolerance;
W.wrong = W.detected & ~(W.distPath <= opts.Tolerance);
E = W(W.kind == "event", :);
classes = [unique(E.class, 'stable').'; ];
rows = {};
for c = [classes "all events"]
    if c == "all events", S = E; else, S = E(E.class == c, :); end
    n = height(S);  kc = sum(S.correct);  kw = sum(S.wrong);  km = sum(~S.detected);
    ec = dasim.internal.wilson(kc, n);  ew = dasim.internal.wilson(kw, n);  em = dasim.internal.wilson(km, n);
    d = S.distPath(S.correct);  dm = S.distMid(S.detected);
    rows(end+1, :) = {c, n, kc, ec(1), ec(2), kw, ew(1), ew(2), km, em(1), em(2), med(d), q25(d), q75(d), med(dm)}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'class','n','correct','correctLo','correctHi','wrongPosition','wrongLo','wrongHi','missed','missedLo','missedHi','posErrMedian_m','posErrQ25','posErrQ75','distToMidPosMedian_m'});
T.class = string(T.class);
Qw = W(W.kind == "quiet", :);  n = height(Qw);  k = sum(Qw.detected);  ci = dasim.internal.wilson(k, n);
Q = table(n, k, k/n, ci(1), ci(2), 'VariableNames', {'quietWindows','falseAlarms','rate','lo','hi'});
end
function v = med(x), if isempty(x), v = NaN; else, v = median(x); end, end
function v = q25(x), if isempty(x), v = NaN; else, v = quantile(x, 0.25); end, end
function v = q75(x), if isempty(x), v = NaN; else, v = quantile(x, 0.75); end, end
