function crossFigureWalking(root, figDir)
%CROSSFIGUREWALKING  Figure 2 of CROSS_BASELINE_RULES.md section 7: the dev walking window with the median improvement (B+Base score minus B score), before and after the baseline.
arguments
    root (1,1) string
    figDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'figures')
end
dirP = fullfile(tempdir, 'cross_baseline');
C = crossSetup(root);  R = C.rec;  M = C.M;  W = C.W;
Sc = load(fullfile(dirP, 'scores_dev_p2.mat')).Sc;
Sc = Sc(Sc.kind == "event" & Sc.mode == "all" & Sc.testRec == Sc.rec & Sc.kept, :);
a = Sc(Sc.detector == "B+Base", :);  b = Sc(Sc.detector == "B", :);
[~, ia, ib] = intersect(a.window, b.window);  w = a.window(ia);  imp = a.score(ia) - b.score(ib);
isW = M.class(w) == "walking";  w = w(isW);  imp = imp(isW);
fprintf('dev walking windows kept: %d, improvements (B+Base - B): %s\n', numel(w), mat2str(round(imp.', 1)));
[~, o] = sort(abs(imp - median(imp)));  i = w(o(1));  fprintf('chosen window %d (improvement %.1f, median %.1f)\n', i, imp(o(1)), median(imp));
S = find(R.name == M.recording(i));  ch = W.c0(i):(W.c0(i) + 299);
ok = find(R.day == R.day(S) & (1:height(R)).' ~= S);  P = [];
for q = ok.', for p = 1:R.nP(q)
    E = load(fullfile(dirP, sprintf('piece_%02d_%02d.mat', q, p)), 'E').E(ch, 1);  E(~C.quiet{q}(ch, p)) = NaN;  P = [P, E]; %#ok<AGROW>
end, end
cnt = sum(~isnan(P), 2);  valid = cnt >= 3;  e0 = median(P, 2, 'omitnan').';
ind = find(~valid);  if ~isempty(ind), e0(ind) = interp1(find(valid), e0(valid), ind, 'linear', 'extrap'); end
e0f = max(e0, 0.01 * median(e0));
X = double(load(M.file(i)).X);
Xf = dasim.internal.bandpass(X, 500, [8 200], 2);
Env = movmean(Xf.^2, 125, 2);                       % 0.25 s mean power
z = (0:299) * M.spacing(i);  t = (0:size(X, 2) - 1) / 500;
% labelled path
A = brnoEvents(root, AllFolders=true);  Rr = A(A.recording == M.recording(i), :);  j = W.labelRow(i);
rows = Rr.ymin(j):Rr.ymax(j);  tt = (rows - W.r0(i)) * Rr.spr(1) / 20000;  zz = (Rr.traj{j}(:).' - ch(1)) * M.spacing(i);
in = tt >= 0 & tt <= 8;
fig = figure('Visible', 'off', 'Position', [50 50 1400 650]);  tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
for k = 1:2
    ax = nexttile(tl);
    if k == 1, Z = Env; ttl = 'before: band energy (8-200 Hz, 0.25 s mean)'; else, Z = Env ./ e0f(:); ttl = 'after: divided by the baseline of the other recordings of the day'; end
    imagesc(ax, z, t, Z.');  set(ax, 'YDir', 'normal');  colormap(ax, turbo);  caxis(ax, [0 prctile99(Z)]);  colorbar(ax);
    hold(ax, 'on');  plot(ax, zz(in), tt(in), 'w:', 'LineWidth', 2);
    xlabel(ax, 'distance along the window [m]');  ylabel(ax, 'time [s]');  title(ax, ttl, 'FontSize', 10);
end
title(tl, sprintf('Walking, %s, curve %d (dev, the window with the median change of score): dotted = labelled path; same axes, own colour scale', extractBefore(M.recording(i), "_20"), M.curve(i)), 'FontSize', 10, 'Interpreter', 'none');
exportgraphics(fig, fullfile(figDir, 'cross_baseline_walking_window.png'), 'Resolution', 300);  close(fig);
end
function v = prctile99(Z), s = sort(Z(:));  v = s(max(1, round(0.995 * numel(s)))); end
