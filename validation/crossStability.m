function crossStability(root, outDir, figDir)
%CROSSSTABILITY  Part 2, items 3 and 10 (figure 1): how stable are the channel levels between recordings (CROSS_BASELINE_RULES.md sections 6, 7). Labels and quiet energies only.
arguments
    root (1,1) string
    outDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
    figDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'figures')
end
dirP = fullfile(tempdir, 'cross_baseline');
C = crossSetup(root);  R = C.rec;  nR = height(R);  nC = 1663;
L = nan(nC, nR);  nq = zeros(nC, nR);
for q = 1:nR
    for p = 1:R.nP(q)
        E = load(fullfile(dirP, sprintf('piece_%02d_%02d.mat', q, p)), 'E').E(:, 1);
        e = E(1:nC);  e(~C.quiet{q}(1:nC, p)) = NaN;
        if p == 1, A = e; else, A = [A, e]; end %#ok<AGROW>
    end
    L(:, q) = median(A, 2, 'omitnan');  nq(:, q) = sum(~isnan(A), 2);
end
rows = {};
for a = 1:nR
    for b = a + 1:nR
        ok = ~isnan(L(:, a)) & ~isnan(L(:, b));
        if nnz(ok) < 100, continue, end
        rho = corrSpearman(L(ok, a), L(ok, b));
        rows(end+1, :) = {R.name(a), R.name(b), R.day(a) == R.day(b), nnz(ok), rho}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'recordingA','recordingB','sameDay','channels','spearman'});  T.recordingA = string(T.recordingA);  T.recordingB = string(T.recordingB);
writetable(T, fullfile(outDir, 'cross_stability_pairs.csv'));
for sd = [true false]
    s = T.spearman(T.sameDay == sd);
    fprintf('Spearman, %s: %d pairs, median %.2f, min %.2f, max %.2f\n', ternary(sd, 'same day', 'different days'), numel(s), median(s), min(s), max(s));
end
% rank percentile of channels 53, 91-99, 304
rowsP = {};
for q = 1:nR
    v = L(:, q);  ok = ~isnan(v);  rk = nan(nC, 1);  [~, o] = sort(v(ok));  idx = find(ok);  rk(idx(o)) = (1:nnz(ok)) / nnz(ok);
    rowsP(end+1, :) = {R.name(q), R.day(q), rk(53), max(rk(91:99)), rk(304), nq(53, q), min(nq(91:99, q)), nq(304, q)}; %#ok<AGROW>
end
TP = cell2table(rowsP, 'VariableNames', {'recording','day','pct_ch53','pct_ch91to99_max','pct_ch304','quietPieces53','quietPieces91to99_min','quietPieces304'});
TP.recording = string(TP.recording);  TP.day = string(TP.day);
writetable(TP, fullfile(outDir, 'cross_stability_channels.csv'));  disp(TP);
% figure 1
fig = figure('Visible', 'off', 'Position', [50 50 1300 700]);  ax = axes(fig);  hold(ax, 'on');
d17 = find(R.day == "2023-04-17");  cm = lines(numel(d17));
for k = 1:numel(d17), plot(ax, 1:nC, L(:, d17(k)), 'Color', [cm(k, :) 0.7]); end
set(ax, 'YScale', 'log');  xlabel(ax, 'channel number');  ylabel(ax, 'quiet band energy 8-200 Hz (counts^2, unknown units)');
ev = find(C.M.kind == "event" & ismember(C.M.recording, R.name(d17)));
yl = ylim(ax);
for i = ev.', c0 = C.W.c0(i);  line(ax, [c0 c0 + 299], [yl(1) yl(1)] * 1.15, 'Color', 'k', 'LineWidth', 3); end
for c = [53 91 99 304], xline(ax, c, ':', string(c), 'Color', [0.4 0.4 0.4]); end
legend(ax, extractBefore(R.name(d17), "_2023"), 'Location', 'eastoutside', 'Interpreter', 'none');
title(ax, 'Quiet level of every channel, recordings of 17 April (black bars: the channels of the event windows)');
exportgraphics(fig, fullfile(figDir, 'cross_baseline_channel_levels.png'), 'Resolution', 300);  close(fig);
end

function r = corrSpearman(x, y)
rx = rankOf(x);  ry = rankOf(y);
r = corrcoef(rx, ry);  r = r(1, 2);
end
function r = rankOf(x)
[s, o] = sort(x);  r = zeros(size(x));  i = 1;  n = numel(x);
while i <= n
    j = i;  while j < n && s(j + 1) == s(i), j = j + 1; end
    r(o(i:j)) = (i + j) / 2;  i = j + 1;
end
end
function v = ternary(c, a, b), if c, v = a; else, v = b; end, end
