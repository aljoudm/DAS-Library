function movingFigures(root, cache, outDir)
%MOVINGFIGURES  Waterfalls (real | old static simulation | new moving simulation) and spectra for walking and vehicle.
%   movingFigures(root, cache, outDir)  writes outDir/paper_waterfalls.png (real | new, 2 rows), outDir/moving_compare.png (real | old | new) and
%   outDir/moving_spectra.png. Same axes in every row: distance from the event channel (the source position at the middle of the excerpt)
%   and time. Every panel: envelope of the 8-200 Hz band (30 ms), colour scale from 0 to its own 99.5 % value (absolute amplitudes are not
%   comparable). Real events: dev recordings (walking2 curve 0, auto4_145055 curve 4), a 8 s (walking) or 6 s (vehicle) excerpt from the middle of
%   the labelled curve. Simulated: device B (the real spacing, 1 m), a moving source with a speed like the real one, seed 11. The static
%   (old) walking simulation is a source that stays. White dotted line: the straight-line fit of the hand-drawn label curve (real), the true path (simulated). Real horizontal stripes: loud, fading channels of the real fibre (not modelled).
T = brnoEvents(root);
D = studyDevices();
cases = struct('cls', {"walking", "vehicle"}, 'rec', {"walking2_2023-04-17T122153+0100", "auto4_2023-06-06T145055+0100"}, ...
               'curve', {0, 4}, 'dur', {8, 6}, 'half', {20, 45}, 'speed', {1.5, 10});
nR = numel(cases);
fig1 = figure('Visible', 'off', 'Position', [50 50 1100 900]);
t1 = tiledlayout(fig1, nR, 2, 'TileSpacing', 'compact');
fig2 = figure('Visible', 'off', 'Position', [50 50 1600 900]);
t2 = tiledlayout(fig2, nR, 3, 'TileSpacing', 'compact');
for r = 1:nR
    c = cases(r);
    ev = T(T.recording == c.rec & T.curve == c.curve, :);
    [E, z, tt, path] = realPanel(ev, c.dur, c.half);
    [Eo, zo, to, ~] = simPanel(D.B, c.cls, 0, c.dur, c.half);                  % old: stays
    [En, zn, tn, pn] = simPanel(D.B, c.cls, c.speed, c.dur, c.half);          % new: moves
    sp = realSpeed(ev);
    ttl = @(s) sprintf('%s: %s', c.cls, s);
    ax = nexttile(t1);  water(ax, E, z, tt, ttl(sprintf('real (Brno %s curve %d, speed %.1f m/s)', extractBefore(c.rec, "_"), c.curve, sp)), path.z, path.t);
    ax = nexttile(t1);  water(ax, En, zn, tn, ttl(sprintf('simulated, moving at %.1f m/s (device B)', c.speed)), pn.z, pn.t);
    ax = nexttile(t2);  water(ax, E, z, tt, ttl('real'), path.z, path.t);
    ax = nexttile(t2);  water(ax, Eo, zo, to, ttl('old: source stays'), [], []);
    ax = nexttile(t2);  water(ax, En, zn, tn, ttl(sprintf('new: moves at %.1f m/s', c.speed)), pn.z, pn.t);
end
title(t1, 'Real (left) and simulated (right) waterfalls, same axes', 'FontSize', 11);
title(t2, 'Real | old (source stays) | new (moving source): same axes, device B, each panel normalised to its own 99.5 % value', 'FontSize', 11);
exportgraphics(fig1, fullfile(outDir, 'paper_waterfalls.png'), 'Resolution', 150);
exportgraphics(fig2, fullfile(outDir, 'moving_compare.png'), 'Resolution', 100);
close(fig1);  close(fig2);

% spectra
fig3 = figure('Visible', 'off', 'Position', [50 50 1300 500]);
t3 = tiledlayout(fig3, 1, 2, 'TileSpacing', 'compact');
fg = 8:2:200;
for cls = ["walking" "vehicle"]
    R = load(fullfile(cache, "real_" + cls + ".mat")).R;  role = cellfun(@(f) f.role, R);
    SO = load(fullfile(cache, "sim_" + cls + "_B.mat")).R;
    SN = load(fullfile(cache, "sim_" + cls + "_B_mov.mat")).R;
    ax = nexttile(t3);  hold(ax, 'on');
    mo = cell2mat(cellfun(@(s) s.psd(:).', SO, 'UniformOutput', false));
    mn = cell2mat(cellfun(@(s) s.psd(:).', SN, 'UniformOutput', false));
    fill(ax, [fg fliplr(fg)], [quant(mn, 0.05) fliplr(quant(mn, 0.95))], [0.6 0.85 0.6], 'EdgeColor', 'none', 'FaceAlpha', 0.6, 'DisplayName', 'new (moving) 5-95 %');
    plot(ax, fg, quant(mo, 0.5), '-', 'Color', [0.85 0.4 0], 'LineWidth', 1.8, 'DisplayName', 'old (static) median');
    plot(ax, fg, quant(mn, 0.5), '-', 'Color', [0 0.5 0], 'LineWidth', 1.8, 'DisplayName', 'new (moving) median');
    isd = find(role == "dev");
    for i = 1:numel(isd)
        h = plot(ax, fg, movmean(R{isd(i)}.psd, 3), '-', 'Color', [0.2 0.4 0.9 0.5], 'LineWidth', 0.8);
        if i == 1, h.DisplayName = 'real, dev events'; else, h.HandleVisibility = 'off'; end
    end
    set(ax, 'XScale', 'log', 'YScale', 'log'); grid(ax, 'on'); xlim(ax, [8 200]); legend(ax, 'Location', 'southwest', 'FontSize', 8);
    xlabel(ax, 'frequency [Hz]'); ylabel(ax, 'power fraction per 2 Hz bin (sum = 1)'); title(ax, cls + ": normalised spectrum at the event channel (device B)");
end
exportgraphics(fig3, fullfile(outDir, 'moving_spectra.png'), 'Resolution', 100);
close(fig3);
end

function sp = realSpeed(ev)
tr = ev.traj{1}(:).';  tt = (0:numel(tr)-1) * ev.spr / 20000;
p = polyfit(tt, tr * ev.spacing, 1);  sp = abs(p(1));
end

function [E, z, t, path] = realPanel(ev, dur, half)
dt = ev.spr / 20000;
rmid = round((ev.ymin + ev.ymax) / 2);
nr = ceil(dur / dt) + 1;
r0 = max(0, rmid - floor(nr/2));  r1 = min(floor(ev.nt / ev.spr) - 1, r0 + nr - 1);
tr = double(ev.traj{1}(:).');
cmid = double(round(tr(min(numel(tr), max(1, rmid - ev.ymin + 1)))));
ch = max(1, round(cmid - half/ev.spacing)) : min(ev.nch, round(cmid + half/ev.spacing));
[X, t] = brnoSlab(ev.h5, ch, r0, r1, ev.spr, ev.nt, 40);
Xb = dasim.internal.bandpass(double(X), 500, [8 200], 2);
n = min(size(Xb, 2), round(dur * 500));
E = sqrt(movmean(Xb(:, 1:n).^2, 15, 2));  t = t(1:n);
z = (ch - cmid) * ev.spacing;
rows = ev.ymin:ev.ymax;  tp = (rows - r0 + 0.5) * dt;
c = polyfit(tp, tr(1:numel(rows)), 1);  zp = (polyval(c, tp) - cmid) * ev.spacing;      % straight-line fit of the hand-drawn label curve (its speed)
path.t = tp;  path.z = zp;
end

function [E, z, t, path] = simPanel(dev, cls, speed, dur, half)
P = dasim.internal.eventParams(cls);  prm = P.Default;
dirn = 1;
args = {'Position', dev.FiberLength/2, 'Speed', speed, 'Direction', dirn};
if cls == "walking", prm.RingFrequency = 25; end
ev = dasim.event(cls, args{:}, 'Params', prm);
rec = dasim.simulate(dev, ev, Duration=dur, Seed=11);
out = dasim.process(rec);
dec = round(dev.PulseRate / 500);
X = dasim.internal.decimateFft(out.dL, out.fs, dec, 2);
Xb = dasim.internal.bandpass(double(X), 500, [8 200], 2);
E = sqrt(movmean(Xb.^2, 15, 2));
t = (0:size(E, 2)-1) / 500;
z = out.z(:).' - dev.FiberLength/2;
keep = abs(z) <= half;  E = E(keep, :);  z = z(keep);
path.t = rec.t;  path.z = rec.truth.Path - dev.FiberLength/2;  path.z(~rec.truth.OnFiber) = NaN;
if speed == 0, path.t = []; path.z = []; end
end

function water(ax, E, z, t, ttl, pz, pt)
srt = sort(E(:));  hi = srt(max(1, round(0.995 * numel(srt))));
imagesc(ax, z, t, E.');
axis(ax, 'xy'); colormap(ax, turbo); clim(ax, [0 hi]); colorbar(ax);
hold(ax, 'on');
if ~isempty(pz), plot(ax, pz, pt, 'w:', 'LineWidth', 1.2); end
xlabel(ax, 'distance from the event channel [m]'); ylabel(ax, 'time [s]'); title(ax, ttl, 'Interpreter', 'none', 'FontSize', 9);
xlim(ax, [min(z) max(z)]);
end

function q = quant(M, p)
M = sort(M, 1);  n = size(M, 1);  q = zeros(1, size(M, 2));
for j = 1:size(M, 2), q(j) = interp1(1:n, M(:, j), 1 + (n - 1) * p, 'linear'); end
end
