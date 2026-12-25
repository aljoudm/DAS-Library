function mirrorFigure(root, S0, outFile)
%MIRRORFIGURE  Waterfalls (log band energy 8-200 Hz, 0.1 s bins, all channels) of manipulation, longboard and one car recording with the labelled curves (white) and the predicted second copy S0 - c (dashed magenta).
arguments
    root (1,1) string
    S0 (1,1) double = 1632
    outFile (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'figures', 'mirror_waterfalls.png')
end
C = crossSetup(root);  R = C.rec;  E = mirrorEnvelopes(root);  A = brnoEvents(root, AllFolders=true);
names = ["manipulation_2023-04-17T122847+0100" "longboard_2023-04-17T123543+0100" "auto_2023-04-17T124152+0100"];
fig = figure('Visible', 'off', 'Position', [50 50 1500 1500]);  tl = tiledlayout(fig, 3, 1, 'TileSpacing', 'compact');
for k = 1:3
    q = find(R.name == names(k));  env = double(E{q});  Ar = A(A.recording == names(k), :);
    ax = nexttile(tl);  imagesc(ax, 1:size(env, 1), (1:size(env, 2)) / 10, env.');  set(ax, 'YDir', 'normal');  colormap(ax, turbo);
    caxis(ax, prctile1(env(:), [5 99.7]));  hold(ax, 'on');
    for j = 1:height(Ar)
        r = Ar.ymin(j):Ar.ymax(j);  tr = double(Ar.traj{j}(:)).';  p = floor(r / R.wr(q)) + 1;  off = r - (p - 1) * R.wr(q);
        t = ((p - 1) * 80 + off * R.spr(q) / 20000 * 10) / 10;  v = p <= R.nP(q);
        plot(ax, tr(v), t(v), 'w-', 'LineWidth', 1.2);  plot(ax, S0 - tr(v), t(v), 'm--', 'LineWidth', 1.2);
    end
    xlabel(ax, 'channel');  ylabel(ax, 'time [s]');  xlim(ax, [1 1700]);
    title(ax, sprintf('%s  (white: labelled curves; magenta dashed: predicted second copy at %d - channel)', extractBefore(names(k), "_20"), S0), 'Interpreter', 'none', 'FontSize', 10);
    colorbar(ax);
end
exportgraphics(fig, outFile, 'Resolution', 100);  close(fig);
end
function v = prctile1(x, p), s = sort(x(:));  v = s(max(1, min(numel(s), round(p / 100 * numel(s)))))'; if v(1) == v(2), v(2) = v(1) + 1; end, end
