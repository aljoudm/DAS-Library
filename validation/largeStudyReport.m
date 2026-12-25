function S = largeStudyReport(R, resultsDir, figDir)
%LARGESTUDYREPORT  Tables and 300 dpi figures of the large simulated study (rules: LARGE_STUDY_RULES.md).
%   S = largeStudyReport(R, resultsDir, figDir)     R from largeStudy.
arguments
    R struct
    resultsDir (1,1) string
    figDir (1,1) string
end
if ~isfolder(resultsDir), mkdir(resultsDir); end
if ~isfolder(figDir), mkdir(figDir); end
EV = R.runs;  BG = R.background;
detNames = ["default" "B+R"];  devNames = ["device 1 (gauge 10 m)" "device 2 (gauge 10 m, 1 m spacing)" "device 3 (gauge 20 m)"];
EV.detectorName = detNames(EV.detector).';
EV.eventLabel = EV.eventName + repmat("", height(EV), 1);
EV.eventLabel(EV.moving) = "moving " + EV.eventName(EV.moving);
EV.eventLabel(~EV.moving) = "static " + EV.eventName(~EV.moving);
writetable(EV(:, {'run','device','noisy','eventLabel','strength','rep','seed','position','speed','detectorName','score','threshold','distToPath','detected','correct','wrong'}), fullfile(resultsDir, 'large_study_runs.csv'));
BG.detectorName = detNames(BG.detector).';
writetable(BG, fullfile(resultsDir, 'large_study_background.csv'));
rs = RandStream("mt19937ar", "Seed", 2026);  onoff = ["off" "on"];

events = unique(EV.eventLabel, 'stable');  strengths = unique(EV.strength).';
S.byEvent = group(EV, {'detectorName','noisy','eventLabel','strength'}, rs);
S.byDevice = group(EV, {'detectorName','noisy','device','strength'}, rs);
S.byCase = group(EV, {'detectorName','noisy','eventLabel','device','strength'}, rs);
S.background = BG;
writetable(S.byEvent, fullfile(resultsDir, 'large_study_summary_event.csv'));
writetable(S.byDevice, fullfile(resultsDir, 'large_study_summary_device.csv'));
writetable(S.byCase, fullfile(resultsDir, 'large_study_summary_case.csv'));

% where it starts to fail: weakest strength from which the rate is >= 0.9 at that and every stronger level
rows = {};
for dn = detNames
    for nz = 0:1
        for e = events.'
            r = nan(1, numel(strengths));
            for k = 1:numel(strengths)
                m = S.byEvent.detectorName == dn & S.byEvent.noisy == nz & S.byEvent.eventLabel == e & S.byEvent.strength == strengths(k);
                r(k) = S.byEvent.rate(m);
            end
            ok = r >= 0.9;  first = NaN;
            for k = numel(strengths):-1:1, if ok(k), first = strengths(k); else, break, end, end
            rows(end+1, :) = {dn, nz, e, first, strjoin(compose('%.2f', r), ' ')}; %#ok<AGROW>
        end
    end
end
S.failure = cell2table(rows, 'VariableNames', {'detector','noisy','event','weakestStrengthWithRate90','ratesByStrength'});
S.failure.ratesByStrength = string(S.failure.ratesByStrength);
writetable(S.failure, fullfile(resultsDir, 'large_study_failure_point.csv'));

% ---- figure 1: detection rate against strength, one panel per event
f1 = figure('Visible', 'off', 'Position', [50 50 1500 700]);
tl = tiledlayout(f1, 2, 4, 'TileSpacing', 'compact', 'Padding', 'compact');
col = struct('default', [0.55 0.55 0.55], 'BR', [0.00 0.45 0.70]);
for e = 1:numel(events)
    ax = nexttile(tl);  hold(ax, 'on');
    for dn = detNames
        for nz = 0:1
            m = S.byEvent.detectorName == dn & S.byEvent.noisy == nz & S.byEvent.eventLabel == events(e);
            T = S.byEvent(m, :);  [~, o] = sort(T.strength);  T = T(o, :);
            c = col.default;  if dn == "B+R", c = col.BR; end
            ls = '-';  if nz, ls = '--'; end
            x = log10(T.strength);
            fill(ax, [x; flipud(x)], [T.rateLo; flipud(T.rateHi)], c, 'FaceAlpha', 0.10, 'EdgeColor', 'none', 'HandleVisibility', 'off');
            plot(ax, x, T.rate, ls, 'Color', c, 'LineWidth', 1.6, 'Marker', 'o', 'MarkerSize', 4, 'DisplayName', dn + ", noisy channels " + onoff(nz + 1));
        end
    end
    yline(ax, 0.9, ':', 'Color', [0.3 0.3 0.3], 'HandleVisibility', 'off');
    title(ax, events(e));  ylim(ax, [-0.02 1.02]);  xticks(ax, log10(strengths));  xticklabels(ax, compose('%g', strengths));  xlim(ax, log10(strengths([1 end])) + [-0.1 0.1]);
    if e > 4, xlabel(ax, 'strength (Coupling)'); end
    if mod(e, 4) == 1, ylabel(ax, 'detection rate (correct)'); end
    if e == 1, lg = legend(ax, 'Orientation', 'horizontal', 'NumColumns', 4, 'FontSize', 8);  lg.Layout.Tile = 'south'; end
    grid(ax, 'on');
end
title(tl, 'Detection rate against signal strength (3 devices pooled, 95 % Wilson bands, dotted line = 90 %)');
exportgraphics(f1, fullfile(figDir, 'large_study_detection_rate.png'), 'Resolution', 300);  close(f1);

% ---- figure 2: position error per device (all runs: the position of the maximum is always returned)
f2 = figure('Visible', 'off', 'Position', [50 50 1500 520]);
tl = tiledlayout(f2, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
lim = [20 15 30];
for d = 1:3
    ax = nexttile(tl);  hold(ax, 'on');
    for dn = detNames
        for nz = 0:1
            md = nan(1, numel(strengths));  p95 = md;
            for k = 1:numel(strengths)
                m = EV.detectorName == dn & EV.noisy == nz & EV.device == d & EV.strength == strengths(k);
                e1 = EV.distToPath(m);  md(k) = pct(e1, 50);  p95(k) = pct(e1, 95);
            end
            c = col.default;  if dn == "B+R", c = col.BR; end
            ls = '-';  if nz, ls = '--'; end
            x = log10(strengths);
            plot(ax, x, max(md, 0.05), ls, 'Color', c, 'LineWidth', 1.6, 'Marker', 'o', 'MarkerSize', 4, 'DisplayName', "median, " + dn + ", noisy " + onoff(nz + 1));
            plot(ax, x, max(p95, 0.05), ls, 'Color', c, 'LineWidth', 0.8, 'Marker', 'x', 'MarkerSize', 4, 'HandleVisibility', 'off');
        end
    end
    set(ax, 'YScale', 'log');  yline(ax, lim(d), ':', 'Color', 'r', 'Label', 'limit', 'HandleVisibility', 'off');
    title(ax, devNames(d));  xticks(ax, log10(strengths));  xticklabels(ax, compose('%g', strengths));  xlabel(ax, 'strength (Coupling)');
    if d == 1, ylabel(ax, 'distance to the true path [m] (thick: median, thin x: 95th percentile)'); lg = legend(ax, 'Orientation', 'horizontal', 'NumColumns', 4, 'FontSize', 8);  lg.Layout.Tile = 'south'; end
    grid(ax, 'on');  ylim(ax, [0.05 500]);
end
title(tl, 'Position error per device, all runs of 8 event types');
exportgraphics(f2, fullfile(figDir, 'large_study_position_error.png'), 'Resolution', 300);  close(f2);
end

function T = group(EV, keys, rs)
[g, K] = findgroups(EV(:, keys));
n = splitapply(@numel, EV.run, g);
corr = splitapply(@sum, double(EV.correct), g);  wr = splitapply(@sum, double(EV.wrong), g);  det = splitapply(@sum, double(EV.detected), g);
ci = zeros(numel(n), 2);  for i = 1:numel(n), ci(i, :) = dasim.internal.wilson(corr(i), n(i)); end
st = nan(numel(n), 10);
for i = 1:numel(n)
    e = EV.distToPath(g == i);  ed = EV.distToPath(g == i & EV.detected);
    [m1, m1lo, m1hi] = boot(e, 50, rs);  [p1, p1lo, p1hi] = boot(e, 95, rs);
    st(i, :) = [m1 m1lo m1hi p1 p1lo p1hi max(e) pct(ed, 50) pct(ed, 95) max([ed; NaN], [], 'omitnan')];
end
T = [K table(n, corr, corr ./ n, ci(:, 1), ci(:, 2), wr, n - det, 'VariableNames', {'runs','correct','rate','rateLo','rateHi','wrongPosition','missed'})];
T = [T array2table(st, 'VariableNames', {'errMedian','errMedianLo','errMedianHi','err95','err95Lo','err95Hi','errMax','errMedianDetected','err95Detected','errMaxDetected'})];
end

function p = pct(x, q)
x = sort(x(~isnan(x)));  n = numel(x);
if n == 0, p = NaN; return, end
pos = 1 + (n - 1) * q / 100;  lo = floor(pos);  hi = ceil(pos);  p = x(lo) + (pos - lo) * (x(hi) - x(lo));
end

function [p, lo, hi] = boot(x, q, rs)
x = x(~isnan(x));  n = numel(x);
if n == 0, p = NaN; lo = NaN; hi = NaN; return, end
p = pct(x, q);  b = zeros(1000, 1);
for i = 1:1000, b(i) = pct(x(randi(rs, n, n, 1)), q); end
b = sort(b);  lo = b(25);  hi = b(976);
end
