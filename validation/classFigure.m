function classFigure(className, root, cache, outFile)
%CLASSFIGURE  One figure per class: real waterfall, simulated waterfalls (two devices), and normalised spectra.
%   Real example: the locked-recording event with the largest number of bursts (walking) or the highest passage energy (vehicle).
%   Waterfalls: envelope of the 8-200 Hz band (30 ms), colour scale 0 to the 99.5 % value of each panel (absolute amplitude is not compared).
R  = load(fullfile(cache, "real_" + className + ".mat")).R;
A  = load(fullfile(cache, "sim_" + className + "_A.mat"));
B  = load(fullfile(cache, "sim_" + className + "_B.mat"));
T = brnoEvents(root);  T = T(T.class == className, :);
role = cellfun(@(f) f.role, R);
if className == "running"
    cv = cellfun(@(f) f.curve, R);  role = repmat("locked", size(cv));  role(mod(cv, 2) == 0) = "dev";
end
idx = find(role == "locked");
if className == "vehicle", [~, q] = max(cellfun(@(f) f.score, R(idx))); else, [~, q] = max(cellfun(@(f) f.nBursts, R(idx))); end
q = idx(q);
[F, S] = realEventFeatures(T(q, :), className ~= "vehicle");
% wider slab for the picture: +-40 channels around the event channel
ev = T(q, :);  chW = max(1, F.cstar - 40) : min(ev.nch, F.cstar + 40);
[XW, tW] = brnoSlab(ev.h5, chW, max(0, ev.ymin - 5), min(floor(ev.nt/ev.spr) - 1, ev.ymax + 5), ev.spr, ev.nt, 40);
S.Xb = dasim.internal.bandpass(double(XW), 500, [8 200], 2);  S.t = tW;  S.chans = chW;  S.k = F.cstar - chW(1) + 1;
fig = figure('Visible', 'off', 'Position', [50 50 1500 900]);
tl = tiledlayout(2, 2, 'TileSpacing', 'compact');
title(tl, sprintf('%s: real (Brno, %s curve %d) and simulated', className, T.recording(q), T.curve(q)), 'Interpreter', 'none');
% real waterfall
half = 40;
k = S.k;  c1 = max(1, k - half);  c2 = min(size(S.Xb, 1), k + half);
span = 6;  if className == "vehicle", span = 2; end
t1 = max(1, S.run(1) - span*S.fs);  t2 = min(size(S.Xb, 2), S.run(end) + span*S.fs);  if t2 - t1 > 14*S.fs, t2 = t1 + 14*S.fs; end
E = sqrt(movmean(S.Xb(c1:c2, t1:t2).^2, 15, 2));
ax = nexttile; water(ax, E, S.t(t1:t2) - S.t(t1), ((c1:c2) - k) * S.spacing, sprintf('real: %s, event channel %d, passage %.1f s', T.recording(q), F.cstar, F.passageLen));
for d = ["A" "B"]
    if d == "A", X = A; else, X = B; end
    ex = X.ex;
    zz = (0:size(ex.Xb, 1)-1) * ex.spacing;  kk = ex.k;
    E = sqrt(movmean(ex.Xb.^2, 15, 2));
    ax = nexttile; water(ax, E, ex.t, (zz - zz(kk)), sprintf('simulated, device %s (spacing %g m)', d, ex.spacing));
    if d == "A", xlim(ax, [-40 40]); else, xlim(ax, [-40 40]); end
end
% spectra
ax = nexttile; hold(ax, 'on');
sa = cell2mat(cellfun(@(s) s.psd(:).', X_cell(A.R), 'UniformOutput', false));  sb = cell2mat(cellfun(@(s) s.psd(:).', X_cell(B.R), 'UniformOutput', false));
fg = 8:2:200;
fill(ax, [fg fliplr(fg)], [quant(sa, 0.05) fliplr(quant(sa, 0.95))], [0.8 0.8 0.8], 'EdgeColor', 'none', 'FaceAlpha', 0.7, 'DisplayName', 'sim A 5-95 %');
fill(ax, [fg fliplr(fg)], [quant(sb, 0.05) fliplr(quant(sb, 0.95))], [1 0.85 0.6], 'EdgeColor', 'none', 'FaceAlpha', 0.6, 'DisplayName', 'sim B 5-95 %');
plot(ax, fg, quant(sa, 0.5), 'k-', 'LineWidth', 1.5, 'DisplayName', 'sim A median');
plot(ax, fg, quant(sb, 0.5), 'Color', [0.85 0.4 0], 'LineWidth', 1.5, 'DisplayName', 'sim B median');
first = true;
for i = 1:numel(R)
    if role(i) == "dev", col = [0.2 0.4 0.9]; nm = 'real, dev recordings'; else, col = [0.8 0 0]; nm = 'real, locked recordings'; end
    h = plot(ax, fg, movmean(R{i}.psd, 3), '-', 'Color', [col 0.55], 'LineWidth', 0.8);
    if (role(i) == "dev" && first) || false, h.DisplayName = nm; first = false; else, h.HandleVisibility = 'off'; end
end
hl = plot(ax, fg, movmean(R{q}.psd, 3), '-', 'Color', [0.8 0 0], 'LineWidth', 2, 'DisplayName', 'real, shown event (locked)');
set(ax, 'XScale', 'log', 'YScale', 'log'); grid(ax, 'on'); legend(ax, 'Location', 'southwest', 'FontSize', 8);
xlabel(ax, 'frequency [Hz]'); ylabel(ax, 'power fraction per 2 Hz bin (sum = 1)'); title(ax, 'Normalised spectrum at the event channel (8-200 Hz)');
xlim(ax, [8 200]);
exportgraphics(fig, outFile, 'Resolution', 300);
close(fig);
end

function water(ax, E, t, z, ttl)
in = abs(z) <= 15;  if nnz(in) < 3, in = true(size(z)); end          % colour scale from the central +-15 m
srt = sort(reshape(E(in, :), [], 1));  hi = srt(max(1, round(0.995 * numel(srt))));
imagesc(ax, z, t, E.');
axis(ax, 'xy'); colormap(ax, turbo); clim(ax, [0 hi]); colorbar(ax);
xlabel(ax, 'distance from the event channel [m]'); ylabel(ax, 'time [s]'); title(ax, ttl, 'Interpreter', 'none', 'FontSize', 9);
end

function c = X_cell(R)
c = R;
end

function q = quant(M, p)
M = sort(M, 1);  n = size(M, 1);
q = zeros(1, size(M, 2));
for j = 1:size(M, 2)
    q(j) = interp1(1:n, M(:, j), 1 + (n - 1) * p, 'linear');
end
end
