function S = baselineStudyReport(workDir, resultsDir, figDir)
%BASELINESTUDYREPORT  Tables and figures of baselineStudy (rules: BASELINE_RULES.md). Base MATLAB only.
arguments
    workDir (1,1) string = fullfile(tempdir, 'baseline_study')
    resultsDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
    figDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'figures')
end
limit = [20 15 30];  q = 0.05;
condNames = ["clean" "assumed noisy channels" "measured noise model"];
detNames = ["v0" "A" "B" "AB" "v0+Base" "B+Base" "v0+BaseOld" "B+BaseOld"];
types = ["sine (whole recording)" "walking" "running" "digging" "climbing"];
sEdges = logspace(log10(0.05), log10(3), 5);
EV = table();  FA = zeros(0, 8);  faRows = {};
for d = 1:3
    for g = 1:3
        B = load(fullfile(workDir, sprintf('cell_d%d_g%d.mat', d, g)));
        n = size(B.bgCal, 1);  k = ceil((n + 1) * (1 - q));
        thr = nan(1, 8);
        for j = 1:8
            if all(isnan(B.bgCal(:, j))), continue, end
            x = sort(B.bgCal(:, j));  thr(j) = x(min(k, n));
            fa = sum(B.bgChk(:, j) > thr(j));  ci = dasim.internal.wilson(fa, size(B.bgChk, 1));
            faRows(end+1, :) = {d, g, char(detNames(j)), fa, size(B.bgChk, 1), fa / size(B.bgChk, 1), ci(1), ci(2), thr(j)}; %#ok<AGROW>
        end
        e = B.ev;  m = height(e);
        cor = false(m, 8);  det = false(m, 8);
        for j = 1:8
            det(:, j) = e.score(:, j) > thr(j);
            cor(:, j) = det(:, j) & abs(e.pos(:, j) - e.position) <= limit(d);
        end
        T = table(e.device, e.cond, e.site, e.type, e.position, e.strength, 'VariableNames', {'device','cond','site','type','position','strength'});
        T.cor = cor;  T.det = det;  T.err = abs(e.pos - e.position);
        EV = [EV; T]; %#ok<AGROW>
    end
end
FAt = cell2table(faRows, 'VariableNames', {'device','cond','detector','falseAlarms','checkRuns','rate','lo','hi','threshold'});
writetable(FAt, fullfile(resultsDir, 'baseline_study_falsealarms.csv'));
EV.sBin = discretize(EV.strength, sEdges);
rows = {};
for c = 1:3
    for sel = ["all" "sine" "other" "s1" "s2" "s3" "s4"]
        m = EV.cond == c;
        switch sel
            case "sine", m = m & EV.type == 1;
            case "other", m = m & EV.type > 1;
            case {"s1","s2","s3","s4"}, m = m & EV.sBin == double(extractAfter(sel, 1));
        end
        nn = sum(m);
        for j = 1:8
            if c == 1 && j > 6, continue, end
            kk = sum(EV.cor(m, j));  ci = dasim.internal.wilson(kk, nn);
            rows(end+1, :) = {condNames(c), char(sel), char(detNames(j)), nn, kk, kk / nn, ci(1), ci(2)}; %#ok<AGROW>
        end
    end
end
R = cell2table(rows, 'VariableNames', {'condition','subset','detector','runs','correct','rate','lo','hi'});
writetable(R, fullfile(resultsDir, 'baseline_study_rates.csv'));
% verdict per condition and baseline detector against the best detector without baseline (all runs)
vr = {};
for c = 1:3
    r = R(R.condition == condNames(c) & R.subset == "all", :);
    nb = r(ismember(r.detector, {'v0','A','B','AB'}), :);  [~, ib] = max(nb.rate);  best = nb(ib, :);
    for nm_ = ["v0+Base" "B+Base" "v0+BaseOld" "B+BaseOld"]
        x = r(r.detector == nm_, :);  if isempty(x), continue, end
        if x.lo > best.hi, v = "helps"; elseif x.hi < best.lo, v = "does not help (worse)"; else, v = "no clear difference"; end
        vr(end+1, :) = {condNames(c), char(nm_), x.rate, x.lo, x.hi, best.detector{1}, best.rate, best.lo, best.hi, char(v)}; %#ok<AGROW>
    end
end
V = cell2table(vr, 'VariableNames', {'condition','detector','rate','lo','hi','bestWithoutBaseline','bestRate','bestLo','bestHi','verdict'});
writetable(V, fullfile(resultsDir, 'baseline_study_verdict.csv'));
S.rates = R;  S.verdict = V;  S.falseAlarms = FAt;  S.events = EV;
% figures
col = lines(8);
f1 = figure('Visible', 'off', 'Position', [50 50 1500 640]);  tl = tiledlayout(f1, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
for c = 1:3
    ax = nexttile(tl);  hold(ax, 'on');  r = R(R.condition == condNames(c) & R.subset == "all", :);
    nd = 6 + 2 * (c > 1);
    for j = 1:nd
        x = r(r.detector == detNames(j), :);
        bar(ax, j, x.rate, 'FaceColor', col(j, :));  errorbar(ax, j, x.rate, x.rate - x.lo, x.hi - x.rate, 'k', 'LineWidth', 1.2);
    end
    set(ax, 'XTick', 1:nd, 'XTickLabel', detNames(1:nd), 'XTickLabelRotation', 60);  ylim(ax, [0 1]);  grid(ax, 'on');  title(ax, condNames(c));
    if c == 1, ylabel(ax, 'correct detection rate (5 % false alarms)'); end
end
title(tl, 'Baseline study (simulated sites): detection rate of every detector, 95 % Wilson intervals, all events');
exportgraphics(f1, fullfile(figDir, 'baseline_study_rates.png'), 'Resolution', 300);  close(f1);
f2 = figure('Visible', 'off', 'Position', [50 50 1500 520]);  tl = tiledlayout(f2, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');  hh = gobjects(1, 5);
show = [1 3 5 6 7];  lab = detNames(show);
for c = 1:3
    ax = nexttile(tl);  hold(ax, 'on');
    for ii = 1:numel(show)
        j = show(ii);  if c == 1 && j > 6, continue, end
        y = zeros(1, 4);  lo = y;  hi = y;
        for b = 1:4
            x = R(R.condition == condNames(c) & R.subset == "s" + b & R.detector == detNames(j), :);  y(b) = x.rate;  lo(b) = x.lo;  hi(b) = x.hi;
        end
        xc = sqrt(sEdges(1:4) .* sEdges(2:5));
        fill(ax, [xc fliplr(xc)], [lo fliplr(hi)], col(j, :), 'FaceAlpha', 0.10, 'EdgeColor', 'none');
        hh(ii) = plot(ax, xc, y, '-o', 'Color', col(j, :), 'LineWidth', 1.6);
    end
    set(ax, 'XScale', 'log');  ylim(ax, [-0.02 1.02]);  grid(ax, 'on');  xlabel(ax, 'strength (Coupling), geometric bin centre');  title(ax, condNames(c));
    if c == 1, ylabel(ax, 'correct detection rate'); end
end
lg = legend(hh(isgraphics(hh)), cellstr(lab(isgraphics(hh))), 'Orientation', 'horizontal');  lg.Layout.Tile = 'south';
title(tl, 'Baseline study: detection rate against strength (4 bins), with and without the baseline');
exportgraphics(f2, fullfile(figDir, 'baseline_study_strength.png'), 'Resolution', 300);  close(f2);
end
