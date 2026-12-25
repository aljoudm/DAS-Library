function T = crossLineSimReport(outDir, workDir)
%CROSSLINESIMREPORT  Tables of the simulated test of the line-following score (CROSS_BASELINE_RULES.md, part 4).
arguments
    outDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
    workDir (1,1) string = fullfile(tempdir, 'cross_line_sim')
end
fnm = ["B" "Line"];  dets = ["B+Base" "Line+Base"];  tn = ["walking" "running" "vehicle" "sine (static)"];  cn = ["assumed noisy channels" "measured noise model"];  tol = 20;
rowsC = {};  rowsF = {};  rowsR = {};
for g = 2:3
    S = load(fullfile(workDir, sprintf('cell_g%d.mat', g)));
    thr = zeros(1, 2);  det = false(height(S.ev), 2);  cor = det;
    for d = 1:2
        q = sort(S.bgCal(:, d));  n = numel(q);  thr(d) = q(min(n, ceil((n + 1) * 0.95)));
        k = sum(S.bgChk(:, d) > thr(d));  ci = dasim.internal.wilson(k, numel(S.bgChk(:, d)));
        rowsF(end+1, :) = {cn(g-1), dets(d), n, thr(d), numel(S.bgChk(:, d)), k, k / numel(S.bgChk(:, d)), ci(1), ci(2)}; %#ok<AGROW>
        sc = S.ev.("score" + fnm(d));  dist = S.ev.("dist" + fnm(d));
        det(:, d) = sc > thr(d);  cor(:, d) = det(:, d) & dist <= tol;
    end
    for t = [1:4 0]
        m = S.ev.type == t;  if t == 0, m = true(height(S.ev), 1);  nm = "all four types"; else, nm = tn(t); end
        for d = 1:2
            k = sum(cor(m, d));  n = sum(m);  ci = dasim.internal.wilson(k, n);
            rowsC(end+1, :) = {cn(g-1), nm, dets(d), n, k, k / n, ci(1), ci(2), sum(det(m, d) & ~cor(m, d)), sum(~det(m, d))}; %#ok<AGROW>
        end
        [p, b, c] = mcnemarExact(cor(m, 2), cor(m, 1));
        rowsC(end+1, :) = {cn(g-1), nm, "McNemar line vs B+Base: only line correct " + b + ", only B+Base " + c, n, NaN, NaN, NaN, NaN, NaN, p}; %#ok<AGROW>
    end
    for i = 1:height(S.ev)
        for d = 1:2
            rowsR(end+1, :) = {cn(g-1), tn(S.ev.type(i)), S.ev.seed(i), S.ev.strength(i), dets(d), S.ev.("score" + fnm(d))(i), S.ev.("pos" + fnm(d))(i), S.ev.("dist" + fnm(d))(i), thr(d), det(i, d), cor(i, d)}; %#ok<AGROW>
        end
    end
end
T = cell2table(rowsC, 'VariableNames', {'condition','eventType','detector','runs','correct','rate','lo','hi','wrongPosition','missed_or_p'});
F = cell2table(rowsF, 'VariableNames', {'condition','detector','thresholdRuns','threshold','checkRuns','falseAlarms','rate','lo','hi'});
Rr = cell2table(rowsR, 'VariableNames', {'condition','eventType','seed','strength','detector','score','position','distToPath','threshold','detected','correct'});
writetable(T, fullfile(outDir, 'cross_line_sim_by_case.csv'));  writetable(F, fullfile(outDir, 'cross_line_sim_falsealarms.csv'));  writetable(Rr, fullfile(outDir, 'cross_line_sim_runs.csv'));
disp(F);  disp(T);
end
