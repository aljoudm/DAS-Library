% LAB 1  Gauge length. How do the gauge length G and the event width W set the amplitude and the width of what we measure?
addpath(fileparts(fileparts(fileparts(mfilename('fullpath')))));            % folder that contains +dasim
Gs = [5 10 20 40];  Ws = [2 5 10 20 40];  R = 10;  dx = 0.05;               % resolution R [m]; dx: fine grid of the theory
peak = zeros(numel(Gs), numel(Ws));  fw = peak;  ideal = peak;  withR = peak;  fwTh = peak;  fwR = peak;
for g = 1:numel(Gs)
    dev = dasim.device("generic", FiberLength=400, GaugeLength=Gs(g), Resolution=R, ChannelSpacing=1);
    for w = 1:numel(Ws)
        a = 0;                                                                % profile of the rms of dL along the fibre, averaged over 10 random fibres (the speckle of one fibre scatters it)
        for seed = 10:10:100
            rec = dasim.simulate(dev, dasim.event("sine", Position=200, Width=Ws(w), Frequency=100, Amplitude=30e-9), Duration=0.2, Noise=false, Seed=seed);
            a = a + sqrt(mean(double(dasim.process(rec).dL).^2, 2)) / 10;
        end
        peak(g, w) = max(a) / sqrt(mean(rec.truth.dL.^2));  fw(g, w) = sum(a >= max(a)/2) * dev.ChannelSpacing;
        r = ones(1, round(R/dx)) / round(R/dx);   % refined theory (added after the first run, see RESULTS): the pulse averages the phase over R in the optical field, process.m averages again over one pulse length
        prof = conv(conv(conv(ones(1, round(Ws(w)/dx)) / round(Ws(w)/dx), ones(1, round(Gs(g)/dx))), r), r);
        ideal(g, w) = min(Gs(g), Ws(w)) / Ws(w);  withR(g, w) = max(prof);  fwTh(g, w) = max(Gs(g), Ws(w));  fwR(g, w) = sum(prof >= max(prof)/2) * dx;
    end
end
f = figure('Visible', 'off', 'Position', [50 50 1300 500]);  tl = tiledlayout(f, 1, 2);  c = lines(4);
ax = nexttile(tl);  hold on;  ax2 = nexttile(tl);  hold on;
h = gobjects(1, 4);
for g = 1:4
    plot(ax, Ws, ideal(g, :), '--', 'Color', c(g, :));  plot(ax, Ws, withR(g, :), ':', 'Color', c(g, :), 'LineWidth', 1.5);  h(g) = plot(ax, Ws, peak(g, :), 'o-', 'Color', c(g, :));
    plot(ax2, Ws, fwTh(g, :), '--', 'Color', c(g, :));  plot(ax2, Ws, fwR(g, :), ':', 'Color', c(g, :), 'LineWidth', 1.5);  plot(ax2, Ws, fw(g, :), 'o-', 'Color', c(g, :));
end
xlabel(ax, 'event width W [m]');  ylabel(ax, 'peak amplitude / true amplitude');  title(ax, 'amplitude');
xlabel(ax2, 'event width W [m]');  ylabel(ax2, 'full width at half maximum [m]');  title(ax2, 'width (1 m sampling)');
title(tl, 'circles: simulation (mean of 10 fibres)   dashed: ideal min(G,W)/W and max(G,W)   dotted: refined theory, two pulse averages of R = 10 m');
lg = legend(ax, h, "G = " + Gs + " m");  lg.Layout.Tile = 'south';  lg.Orientation = 'horizontal';
exportgraphics(f, fullfile(fileparts(mfilename('fullpath')), 'figures', 'lab1_gauge.png'), 'Resolution', 300);
fprintf('peak/ideal (rows G, columns W):\n');  disp(round(peak ./ ideal, 2));  fprintf('peak/refined theory:\n');  disp(round(peak ./ withR, 2));  fprintf('FWHM measured - max(G,W) [m]:\n');  disp(fw - fwTh);  fprintf('FWHM measured - refined [m]:\n');  disp(fw - fwR);
% ANSWER: the peak is dL*min(G,W)/W only when G and W are both much larger than the pulse resolution R; below that the pulse averages smear it (to 40 % at G = 5 m).
%         The apparent width is about max(G, W), a little wider because of the pulse. A refined theory with two R averages agrees to 7 % (see RESULTS.md).
