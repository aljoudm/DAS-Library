function Z = finalZone(root)
%FINALZONE  Same-zone comparison of the final test (Part 2.1): events and quiet tiles are compared only where BOTH exist, i.e. tile centres in [lo hi] channels (zone = channel range of the quiet tiles).
%   Detection against the 5 % threshold of the quiet tiles of that zone (dev pool, same zone, other recordings), AUC of event units against quiet tiles of the zone; bootstrap over curves. No new tuning.
arguments, root (1,1) string = string(getenv("DASIM_BRNO_DIR")), end
outDir = fullfile(fileparts(mfilename('fullpath')), 'results');
D = tileData(root);  R = D.R;  T = D.T;
mk = @(n, ty, bd, pl, bs, pe, zn, mi) struct('name', n, 'type', ty, 'band', bd, 'pool', pl, 'base', bs, 'persist', pe, 'zones', zn, 'mirror', mi, 'band2', 0, 'dp', 0);
V = [mk("v0", "classic", 1, "mean", false, 1, 1, false), mk("B+Base(2-200)", "classic", 2, "max", true, 1, 1, false), mk("frozen", "ratio", 2, "max", true, 5, 4, false)];
ScDev = tileScores(D, "dev", V);  Sc = tileScores(D, "final", V);
isQ = @(t) T.kind(t) == "quiet" & T.hiddenShare(t) <= 0.05 & ~T.edge(t);
cen = @(t) T.c0(t) + 150;
% how many event units have a quiet tile of the same recording/day cable with 50 % channel overlap anywhere in dev + final?
allQ = find(isQ(1:height(T)));  qc0 = unique(T.c0(allQ));
U = D.U;  ok = ~isnan(U.tile);  fin = ok & R.role2(U.rec) == "final";
cov = false(height(U), 1);  for u = find(fin).', c0 = T.c0(U.tile(u));  cov(u) = any(abs(qc0 - c0) <= 150); end
fprintf('final event units with a tile: %d; with a quiet tile (any dev/final recording) starting within 150 channels: %d\n', sum(fin), sum(cov(fin)));
zoneLo = 400;  zoneHi = 1200;                                             % centre channel zone of the quiet tiles (tile centres 451-1150)
rows = {};  rng(9);
for v = 1:numel(V)
    pool = ScDev(ScDev.variant == v, :);  pool = pool(isQ(pool.tile) & cen(pool.tile) >= zoneLo & cen(pool.tile) <= zoneHi, :);
    fq = Sc(Sc.variant == v, :);  fq = fq(isQ(fq.tile) & cen(fq.tile) >= zoneLo & cen(fq.tile) <= zoneHi, :);
    pq = [pool.score; fq.score];  s = sort(pq);  n = numel(s);  thr = s(min(n, ceil((n + 1) * 0.95)));
    % event units of the final recordings whose tile centre lies in the zone (both copies count as units, as in the main test)
    ev = find(fin);  ev = ev(cen(U.tile(ev)) >= zoneLo & cen(U.tile(ev)) <= zoneHi);
    sc = nan(numel(ev), 1);  for i = 1:numel(ev), j = find(Sc.variant == v & Sc.tile == U.tile(ev(i)), 1);  if ~isempty(j), sc(i) = Sc.score(j); end, end
    ev = ev(~isnan(sc));  sc = sc(~isnan(sc));
    det = sc > thr;  auc = mean(sc > pq.') + 0.5 * mean(sc == pq.');  auc = mean(auc);
    cl = string(U.rec(ev)) + "_" + string(U.curve(ev));  [uc, ~, ci] = unique(cl);  nc = numel(uc);  kd = accumarray(ci, det);  nn = accumarray(ci, 1);
    bd = zeros(2000, 1);  for b = 1:2000, ix = randi(nc, nc, 1);  bd(b) = sum(kd(ix)) / sum(nn(ix)); end
    rows(end+1, :) = {V(v).name, numel(ev), nc, numel(pq), thr, mean(det), quantile(bd, 0.025), quantile(bd, 0.975), auc}; %#ok<AGROW>
end
Z = cell2table(rows, 'VariableNames', {'variant','eventUnitsInZone','curves','quietTilesInZone','threshold','detRate','detLoCurves','detHiCurves','aucUnitsVsZoneQuiet'});  Z.variant = string(Z.variant);
writetable(Z, fullfile(outDir, 'final_same_zone.csv'));  disp(Z);
end
