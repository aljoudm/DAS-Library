function adSummary(resultsCsv, outMd)
%ADSUMMARY  Markdown tables of the any-device results (by check, stops, failures, rates with Wilson intervals).
R = readtable(resultsCsv, 'TextType', 'string');
n = height(R);
ok = sum(R.Status == "ok");  st = sum(R.Status == "stopped");  fl = sum(R.Status == "failed");
[l1, h1] = adWilson(ok + st, n);  nr = n - st;  [l2, h2] = adWilson(ok, nr);
statusV1 = R.Status;                                         % verdict by the rules of the first run (the first-run file has no V1 columns: its Status is that verdict)
if ismember('cPosV1', R.Properties.VariableNames)
    c1 = ["cSize" "cAxes" "cFinite" "cSeed" "cAmp" "cFreqV1" "cPosV1" "cPowerV1" "cNoisePow" "cSnrP" "cSnrW" "cSnrLevel" "cSave" "cDascore" "cPlot" "cQuiet" "cEval"];
    for i = 1:n
        if R.Status(i) == "stopped", continue, end
        bad = any(arrayfun(@(c) R.(c)(i) == 0, c1)) || R.TooShort(i) == 1 || R.ClearWrong(i) == 1;
        if bad, statusV1(i) = "failed"; else, statusV1(i) = "ok"; end
    end
    okV1 = sum(statusV1 == "ok" | statusV1 == "stopped");  [a1, b1] = adWilson(okV1, n);
end
L = strings(0, 1);
if exist('okV1', 'var'), L(end+1) = sprintf("Judged by the rules of the first run: correct %d of %d = %.3f (%.3f-%.3f).", okV1, n, okV1 / n, a1, b1); L(end+1) = ""; end
L(end+1) = sprintf("Settings: %d (200 random, 20 hand-chosen). Correct (all checks passed, or stopped with a predicted message): %d = %.3f (95%% Wilson %.3f-%.3f). Failed: %d. Of these, stopped with a message: %d; run to the end: %d, all checks passed in %d = %.3f (%.3f-%.3f).", n, ok + st, (ok + st) / n, l1, h1, fl, st, nr, ok, ok / nr, l2, h2);
L(end+1) = "";
L(end+1) = "| check | passed | failed | not run or not applicable |";  L(end+1) = "|---|---|---|---|";
cs = ["cSize" "cAxes" "cFinite" "cSeed" "cAmp" "cFreq" "cPos" "cPower" "cNoisePow" "cSnrP" "cSnrW" "cSnrLevel" "cSave" "cDascore" "cPlot" "cQuiet" "cEval"];
run = R(R.Status ~= "stopped", :);
for c = cs
    v = run.(c);
    L(end+1) = sprintf("| %s | %d | %d | %d |", extractAfter(c, 1), sum(v == 1), sum(v == 0), sum(v < 0 | isnan(v))); %#ok<AGROW>
end
L(end+1) = "";
L(end+1) = "| stop (identifier) | settings |";  L(end+1) = "|---|---|";
[u, ~, j] = unique(R.StopId(R.Status == "stopped"));
for i = 1:numel(u), L(end+1) = sprintf("| %s | %d |", u(i), sum(j == i)); end %#ok<AGROW>
L(end+1) = "";
L(end+1) = "| ID | failure |";  L(end+1) = "|---|---|";
f = R(R.Status == "failed", :);
for i = 1:height(f), L(end+1) = sprintf("| %d | %s |", f.ID(i), strtrim(f.Fail(i))); end %#ok<AGROW>
L(end+1) = "";
pi_ = run.PowInformative;
L(end+1) = sprintf("Power-against-distance check informative (limit below half of the expected slope) in %d of %d settings; clear events in the noisy recordings: %d; found: %d.", sum(pi_ == 1), height(run), sum(run.ClearNoisy == 1, 'omitnan'), sum(run.ClearNoisy == 1 & run.FoundNoisy == 1, 'omitnan'));
writelines(L, outMd);
end
