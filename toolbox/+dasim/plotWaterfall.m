function fig = plotWaterfall(out, hit, opts)
%DASIM.PLOTWATERFALL  Waterfall of |dL| and band energy per channel, with the detection marked.
%
%   fig = dasim.plotWaterfall(out)
%   fig = dasim.plotWaterfall(out, hit)
%   fig = dasim.plotWaterfall(out, hit, Truth=rec.truth, Visible=false)
%
%   Top: |dL| in nm against distance (x) and time (y). Bottom: band energy per channel (nm^2) from
%   dasim.detect, with the detected position. Truth (optional, rec.truth): true event positions are
%   drawn as markers (a moving event: its path, a white line against time, where it is on the fibre). Visible=false creates the figure without showing it (for saving).
%
%   Example
%     out = dasim.process(dasim.simulate(dasim.device("generic", FiberLength=200, PulseRate=1000), dasim.event("walking", Position=100), Duration=2, Seed=1));
%     dasim.plotWaterfall(out, dasim.detect(out));
%
%   LIMITS. The figure is made for looking; it does not change the data.
%
%   See also dasim.detect, dasim.process.

arguments
    out
    hit = []
    opts.Truth = []
    opts.Visible (1,1) logical = true
end
if ~(isstruct(out) && isscalar(out) && all(isfield(out, {'dL', 'z', 't'})))
    error('dasim:plotWaterfall:badInput', 'Input must be a recording: the output of dasim.process or dasim.importRecording. Run  out = dasim.process(rec)  first.');
end
if isempty(hit), hit = dasim.detect(out); end
nm = 1e9;  ul = 'nm';  ul2 = 'nm^2';
if isfield(out, 'Units') && out.Units ~= "m"      % imported recording in other units: shown as they are, never scaled
    nm = 1;  ul = char(out.Units);  ul2 = [ul '^2'];
end

% display only: block maximum over channels if there are many
A = abs(double(out.dL)) * nm;                       % channels x pulses
z = out.z(:);
blk = max(1, ceil(size(A, 1) / 1500));
if blk > 1
    nb = floor(size(A, 1) / blk);
    A = squeeze(max(reshape(A(1:nb*blk, :), blk, nb, []), [], 1));
    z = z(round(blk/2) : blk : nb*blk);
end

vis = 'on';  if ~opts.Visible, vis = 'off'; end
fig = figure('Visible', vis, 'Position', [100 100 900 720], 'Color', 'w');
tl = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

ax1 = nexttile(tl);
imagesc(ax1, z, out.t, A.');
axis(ax1, 'xy');
colormap(ax1, turbo);
cb = colorbar(ax1);  cb.Label.String = ['|dL| [' ul ']'];
if nm == 1e9, clim(ax1, [0, max(20, 10*median(A(:)))]); else, clim(ax1, [0, 10*median(A(:))]); end
xlabel(ax1, 'distance along the fibre [m]');  ylabel(ax1, 'time [s]');
title(ax1, 'Recovered elongation   (red v: detected position, white ^: true position)', 'Interpreter', 'none');
hold(ax1, 'on');                                          % markers on the edges, nothing drawn through the data
plot(ax1, hit.position, out.t(end), 'v', 'MarkerFaceColor', 'r', 'MarkerEdgeColor', 'w', 'MarkerSize', 10);
if ~isempty(opts.Truth)
    for i = 1:numel(opts.Truth)
        plot(ax1, opts.Truth(i).Position, out.t(1), '^', 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k', 'MarkerSize', 9);
        if isfield(opts.Truth, 'Speed') && opts.Truth(i).Speed > 0
            pp = opts.Truth(i).Path;  pp(~opts.Truth(i).OnFiber) = NaN;
            plot(ax1, pp, out.t, 'w:', 'LineWidth', 1.5);
        end
    end
end

ax2 = nexttile(tl);
plot(ax2, out.z, hit.E * nm^2, 'Color', [0.2 0.3 0.7], 'LineWidth', 1);
hold(ax2, 'on');
xline(ax2, hit.position, 'r-', sprintf('detected %.1f m, score %.1f', hit.position, hit.score), 'LineWidth', 1.5, 'LabelOrientation', 'horizontal', 'LabelHorizontalAlignment', 'left');
xline(ax2, [out.z(hit.EdgeChannels + 1), out.z(end - hit.EdgeChannels)], 'Color', [0.45 0.45 0.45], 'LineStyle', '--');   % range searched by detect
set(ax2, 'YScale', 'log');
grid(ax2, 'on');
xlabel(ax2, 'distance along the fibre [m]');
ylabel(ax2, sprintf('energy %g-%g Hz [%s]', hit.Band(1), hit.Band(2), ul2));
title(ax2, 'Band energy per channel (dashed grey: the range searched, edge channels excluded)');
xlim(ax2, [out.z(1) out.z(end)]);
end
