function S = monteCarloReport(workDir, resultsDir, figDir)
%MONTECARLOREPORT  Tables and 300 dpi figures of the Monte Carlo (rules: MONTE_CARLO_RULES.md). Uses only base MATLAB.
%   S = monteCarloReport(workDir, resultsDir, figDir)
arguments
    workDir (1,1) string = fullfile(tempdir, 'monte_carlo')
    resultsDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
    figDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'figures')
end
if ~isfolder(resultsDir), mkdir(resultsDir); end
if ~isfolder(figDir), mkdir(figDir); end
limit = [20 15 30];  events = ["walking" "running" "digging" "climbing" "vehicle" "walking" "running" "vehicle"];
detNames = ["default" "B+R"];  grpNames = ["clean" "assumed noisy channels" "measured noise model"];
RUN = table();  BG = table();
for d = 1:3
    for g = 1:3
        B = load(fullfile(workDir, sprintf('block_d%d_g%d.mat', d, g)));
        RUN = [RUN; B.mine]; %#ok<AGROW>
        distGrid = B.distGrid;
        for q = 1:2
            thr = zeros(1, numel(distGrid));  fa = thr;  nT = thr;
            for j = 1:numel(distGrid)
                c = squeeze(B.bgCal(j, :, q));  n = numel(c);  sc = sort(c(:));
                if q == 1, thr(j) = sc(min(n, ceil((n + 1) * 0.95))); else, thr(j) = dasim.internal.robustThreshold(c(:), 0.05); end
                t = squeeze(B.bgTest(j, :, q));  fa(j) = sum(t > thr(j));  nT(j) = numel(t);
            end
            ci = dasim.internal.wilson(sum(fa), sum(nT));
            BG = [BG; table(d, g, q, sum(fa), sum(nT), sum(fa)/sum(nT), ci(1), ci(2), {thr}, {fa ./ nT}, 'VariableNames', {'device','group','detector','falseAlarms','testRuns','rate','lo','hi','thresholds','rateByDistance'})]; %#ok<AGROW>
        end
    end
end
RUN = sortrows(RUN, 'run');
% long table: one row per run and detector
L = table();
for q = 1:2
    T = RUN(:, {'run','group','device','event','moving','position','strength','distance','speed','seed'});
    T.detector = repmat(q, height(T), 1);
    if q == 1, T.score = RUN.scoreDefault;  T.dist = RUN.distDefault; else, T.score = RUN.scoreB;  T.dist = RUN.distB; end
    T.threshold = nan(height(T), 1);
    for d = 1:3
        for g = 1:3
            r = BG(BG.device == d & BG.group == g & BG.detector == q, :);
            m = T.device == d & T.group == g;
            T.threshold(m) = exp(interp1(distGrid, log(r.thresholds{1}), T.distance(m)));
        end
    end
    L = [L; T]; %#ok<AGROW>
end
L.limit = limit(L.device).';
L.failed = isnan(L.score);
L.detected = L.score > L.threshold;
L.correct = L.detected & L.dist <= L.limit;
L.wrong = L.detected & ~(L.dist <= L.limit);
L.eventName = events(L.event).';
sEdges = logspace(log10(0.02), log10(3), 6);  dEdges = 0:5:30;  pEdges = 50:60:350;
L.sBin = discretize(L.strength, sEdges);  L.dBin = discretize(L.distance, [dEdges(1:end-1) 30.0001]);  L.pBin = discretize(L.position, [pEdges(1:end-1) 350.0001]);
Lw = L;  Lw.threshold(:) = NaN;
writetable(L(:, {'run','group','device','eventName','moving','position','strength','distance','speed','seed','detector','score','threshold','dist','detected','correct','wrong','failed'}), fullfile(resultsDir, 'monte_carlo_runs.csv'));
BGo = BG(:, {'device','group','detector','falseAlarms','testRuns','rate','lo','hi'});  writetable(BGo, fullfile(resultsDir, 'monte_carlo_background.csv'));
rs = RandStream('mt19937ar', 'Seed', 2027);
S.byStrength = cellSummary(L, 'sBin', rs);   S.byDistance = cellSummary(L, 'dBin', rs);
S.byStrength.lo = sEdges(S.byStrength.bin).';  S.byStrength.hi = sEdges(S.byStrength.bin + 1).';
S.byDistance.lo = dEdges(S.byDistance.bin).';  S.byDistance.hi = dEdges(S.byDistance.bin + 1).';
writetable(S.byStrength, fullfile(resultsDir, 'monte_carlo_by_strength.csv'));  writetable(S.byDistance, fullfile(resultsDir, 'monte_carlo_by_distance.csv'));
% strength x distance for each group and detector
H = table();
for q = 1:2, for g = 1:3, for a = 1:5, for b = 1:6
    m = L.detector == q & L.group == g & L.sBin == a & L.dBin == b;  n = sum(m);  k = sum(L.correct(m));
    H = [H; table(q, g, a, b, n, k, k / max(n, 1), 'VariableNames', {'detector','group','strengthBin','distanceBin','runs','correct','rate'})]; end, end, end, end %#ok<AGROW>
writetable(H, fullfile(resultsDir, 'monte_carlo_strength_by_distance.csv'));  S.heat = H;
% factors
facs = {'eventName', 'device', 'group', 'sBin', 'dBin', 'pBin'};  fnames = ["event type" "device" "group" "strength (5 bins)" "distance (6 bins)" "position (5 bins)"];
F = table();
for q = 1:2
    m = L.detector == q;  y = double(L.correct(m));  tot = sum((y - mean(y)).^2);
    for k = 1:numel(facs)
        x = L.(facs{k})(m);  [u, ~, ix] = unique(x);  mu = accumarray(ix, y, [], @mean);  n = accumarray(ix, 1);
        eta = sum(n .* (mu - mean(y)).^2) / tot;
        F = [F; table(detNames(q), fnames(k), eta, max(mu) - min(mu), numel(u), 'VariableNames', {'detector','factor','etaSquared','rateSpread','levels'})]; %#ok<AGROW>
    end
end
S.factors = F;  writetable(F, fullfile(resultsDir, 'monte_carlo_factors.csv'));
% by event type x group x detector (all strengths and distances), device
byType = cellSummary(L, 'event', rs);  byType.name = events(byType.bin).';  writetable(byType, fullfile(resultsDir, 'monte_carlo_by_type.csv'));  S.byType = byType;
byDev = cellSummary(L, 'device', rs);  writetable(byDev, fullfile(resultsDir, 'monte_carlo_by_device.csv'));  S.byDevice = byDev;
S.background = BGo;  S.failedRuns = sum(L.failed(L.detector == 1));  S.nRuns = sum(L.detector == 1);

% ---- figures
col = [0.55 0.55 0.55; 0.00 0.45 0.70];
mk = {S.byStrength, S.byDistance};  xl = {'strength (Coupling), geometric centre of the bin', 'distance of the window from the device [km] (bin centre)'};
f1 = figure('Visible', 'off', 'Position', [50 50 1500 800]);  tl = tiledlayout(f1, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');  h1 = gobjects(1, 2);
for row = 1:2
    for g = 1:3
        ax = nexttile(tl);  hold(ax, 'on');  T = mk{row};
        for q = 1:2
            t = T(T.detector == q & T.group == g, :);  [~, o] = sort(t.bin);  t = t(o, :);
            x = binCentre(t, row);
            fill(ax, [x; flipud(x)], [t.rateLo; flipud(t.rateHi)], col(q, :), 'FaceAlpha', 0.12, 'EdgeColor', 'none');
            h1(q) = plot(ax, x, t.rate, '-o', 'Color', col(q, :), 'LineWidth', 1.6, 'MarkerSize', 4);
        end
        if row == 1, set(ax, 'XScale', 'log'); end
        ylim(ax, [-0.02 1.02]);  grid(ax, 'on');  xlabel(ax, xl{row});  if g == 1, ylabel(ax, 'detection rate (correct)'); end
        if row == 1, title(ax, grpNames(g)); end
    end
end
lg = legend(h1, {'default detector', 'B+R detector'}, 'Orientation', 'horizontal');  lg.Layout.Tile = 'south';
title(tl, 'Monte Carlo: detection rate against strength (top) and distance (bottom); 95 % Wilson bands; all event types and devices mixed');
exportgraphics(f1, fullfile(figDir, 'monte_carlo_detection.png'), 'Resolution', 300);  close(f1);
f2 = figure('Visible', 'off', 'Position', [50 50 1500 800]);  tl = tiledlayout(f2, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');  h2 = gobjects(1, 2);
for row = 1:2
    for g = 1:3
        ax = nexttile(tl);  hold(ax, 'on');  T = mk{row};
        for q = 1:2
            t = T(T.detector == q & T.group == g, :);  [~, o] = sort(t.bin);  t = t(o, :);  x = binCentre(t, row);
            h2(q) = plot(ax, x, max(t.medianErr, 0.05), '-o', 'Color', col(q, :), 'LineWidth', 1.6, 'MarkerSize', 4);
            plot(ax, x, max(t.p95Err, 0.05), '--x', 'Color', col(q, :), 'LineWidth', 0.9);
        end
        set(ax, 'YScale', 'log');  if row == 1, set(ax, 'XScale', 'log'); end
        ylim(ax, [0.05 500]);  grid(ax, 'on');  xlabel(ax, xl{row});  if g == 1, ylabel(ax, 'error [m]: solid median, dashed p95'); end
        if row == 1, title(ax, grpNames(g)); end
    end
end
lg = legend(h2, {'default detector', 'B+R detector'}, 'Orientation', 'horizontal');  lg.Layout.Tile = 'south';
title(tl, 'Monte Carlo: position error of the detections (score above the threshold) against strength (top) and distance (bottom)');
exportgraphics(f2, fullfile(figDir, 'monte_carlo_position_error.png'), 'Resolution', 300);  close(f2);
f3 = figure('Visible', 'off', 'Position', [50 50 1500 480]);  tl = tiledlayout(f3, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
for g = 1:3
    ax = nexttile(tl);  t = H(H.detector == 2 & H.group == g, :);  M = nan(5, 6);
    for i = 1:height(t), if t.runs(i) > 0, M(t.strengthBin(i), t.distanceBin(i)) = t.rate(i); end, end
    imagesc(ax, M);  axis(ax, 'xy');  clim(ax, [0 1]);  colormap(ax, parula);  title(ax, grpNames(g));
    xticks(ax, 1:6);  xticklabels(ax, compose('%d-%d', [dEdges(1:end-1); dEdges(2:end)].'));  yticks(ax, 1:5);  yticklabels(ax, compose('%.2g-%.2g', [sEdges(1:end-1); sEdges(2:end)].'));
    xlabel(ax, 'distance [km]');  if g == 1, ylabel(ax, 'strength (Coupling)'); end
end
cb = colorbar(ax);  cb.Layout.Tile = 'east';  cb.Label.String = 'detection rate, B+R';
title(tl, 'Monte Carlo: detection rate of B+R in strength x distance cells');
exportgraphics(f3, fullfile(figDir, 'monte_carlo_heatmap.png'), 'Resolution', 300);  close(f3);
end

function x = binCentre(t, row)
if row == 1, x = sqrt(t.lo .* t.hi); else, x = (t.lo + t.hi) / 2; end
end

function T = cellSummary(L, binVar, rs)
% detection and position error per detector x group x bin
rows = {};
for q = 1:2
    for g = 1:3
        bins = unique(L.(binVar)(L.detector == q & L.group == g));
        for b = bins(:).'
            m = L.detector == q & L.group == g & L.(binVar) == b;  n = sum(m);  k = sum(L.correct(m));  w = sum(L.wrong(m));
            ci = dasim.internal.wilson(k, n);
            e = L.dist(m & L.detected);  e = e(~isnan(e));
            if isempty(e), md = NaN; p95 = NaN; mx = NaN; ciM = [NaN NaN]; ciP = [NaN NaN]; else
                md = pct(e, 50);  p95 = pct(e, 95);  mx = max(e);  [ciM, ciP] = boot(e, rs);
            end
            rows(end+1, :) = {q, g, b, n, k, k / n, ci(1), ci(2), w, numel(e), md, ciM(1), ciM(2), p95, ciP(1), ciP(2), mx}; %#ok<AGROW>
        end
    end
end
T = cell2table(rows, 'VariableNames', {'detector','group','bin','runs','correct','rate','rateLo','rateHi','wrongPosition','detections','medianErr','medianLo','medianHi','p95Err','p95Lo','p95Hi','maxErr'});
end

function q = pct(x, p)
x = sort(x(:));  n = numel(x);  q = x(max(1, min(n, ceil(p/100 * n))));
end

function [cm, cp] = boot(e, rs)
n = numel(e);  B = 1000;  m = zeros(B, 1);  p = m;
for i = 1:B, s = e(randi(rs, n, n, 1));  m(i) = pct(s, 50);  p(i) = pct(s, 95); end
cm = [pct(m, 2.5) pct(m, 97.5)];  cp = [pct(p, 2.5) pct(p, 97.5)];
end
