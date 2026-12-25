% LAB 5  Two events at once. What is the smallest separation at which both are seen? Rule: two peaks in the energy profile (smoothed over Sm channels) that each stand out by at least half of the highest peak (prominence), each within one gauge length of its true event.
addpath(fileparts(fileparts(fileparts(mfilename('fullpath')))));
if ~exist('Sm', 'var'), Sm = 5; end                                           % channels of smoothing of the energy profile (5 = as in the first run; 1 = none)
Gs = [10 20 40];  seps = [5 10 15 20 25 30 40 50 60 80];  nRun = 20;  f2s = [100 137];  seen = zeros(numel(Gs), numel(seps), 2);   % second event at 100 Hz (same as the first) or 137 Hz
for g = 1:numel(Gs)
    dev = dasim.device("generic", FiberLength=400, GaugeLength=Gs(g), Resolution=10);
    for s = 1:numel(seps)
        for i = 1:nRun, for q = 1:2
            ev = [dasim.event("sine", Position=200 - seps(s)/2, Width=5, Coupling=5), dasim.event("sine", Position=200 + seps(s)/2, Width=5, Coupling=5, Frequency=f2s(q))];
            out = dasim.process(dasim.simulate(dev, ev, Duration=1, Seed=7000 + 10*i));  hit = dasim.detect(out);
            E = movmean(hit.E, Sm);  E([1:hit.EdgeChannels, end-hit.EdgeChannels+1:end]) = 0;                   % smoothed energy profile, edge channels ignored
            pk = find(islocalmax(E, 'MinProminence', 0.5 * max(E)));  [~, o] = sort(E(pk), 'descend');  pk = pk(o);       % peaks that stand out by at least half of the highest peak
            zl = NaN;  zr = NaN;  if numel(pk) >= 2, zl = min(out.z(pk(1:2)));  zr = max(out.z(pk(1:2))); end              % the two highest of them
            seen(g, s, q) = seen(g, s, q) + (abs(zl - (200 - seps(s)/2)) < Gs(g) && abs(zr - (200 + seps(s)/2)) < Gs(g));   % left peak at the left event, right peak at the right one (within one gauge length)
        end, end
    end
end
rate = seen / nRun;  smin = nan(3, 2);
for g = 1:3, for q = 1:2, k = find(rate(g, :, q) >= 0.8, 1);  if ~isempty(k), smin(g, q) = seps(k); end, end, end
f = figure('Visible', 'off', 'Position', [50 50 1300 480]);  tl = tiledlayout(f, 1, 2);
ax = nexttile(tl);  hold(ax, 'on');  c = lines(3);  h = gobjects(1, 3);
for g = 1:3, plot(ax, seps, rate(g, :, 2), '--', 'Color', c(g, :));  h(g) = plot(ax, seps, rate(g, :, 1), 'o-', 'Color', c(g, :));  end
xlabel(ax, 'separation [m]');  ylabel(ax, 'both seen (20 runs)');  title(ax, 'solid: both 100 Hz (in phase)   dashed: 100 Hz and 137 Hz');  lg = legend(ax, h, "G = " + Gs + " m");  lg.Layout.Tile = 'south';  lg.Orientation = 'horizontal';
ax = nexttile(tl);  plot(ax, Gs, max(Gs, 10), 'k--', Gs, smin(:, 1), 'o-', Gs, smin(:, 2), 's--');  xlabel(ax, 'gauge length G [m]');  ylabel(ax, 'smallest separation seen in >= 80 % of runs [m]');  title(ax, 'theory max(G, R), R = 10 m');  legend(ax, 'theory', 'simulation, same frequency', 'simulation, different frequencies', 'Location', 'southoutside');
exportgraphics(f, fullfile(fileparts(mfilename('fullpath')), 'figures', sprintf('lab5_two_events%s.png', repmat('_smooth1', 1, Sm == 1))), 'Resolution', 300);
fprintf('separations [m]: %s\nsame frequency (rows G = 10, 20, 40):\n', num2str(seps));  disp(rate(:, :, 1));  fprintf('different frequencies:\n');  disp(rate(:, :, 2));
fprintf('smallest separation (>= 80 %%), same frequency: %s m; different: %s m (theory 10, 20, 40)\n', num2str(smin(:, 1)'), num2str(smin(:, 2)'));
% ANSWER: with the default detector two equal events are both seen from about 2.5 gauge lengths (G = 10 m), 2 (G = 20 m) and 1.25 (G = 40 m); closer than about gauge + 10 m they merge.
%         That is more than the theory max(G, R). Smoothing the profile over 5 channels explains 5-10 m of it for G = 10 and 20 m, nothing for G = 40 m; a constant 10 m (= R) remains (RESULTS.md 5b).
