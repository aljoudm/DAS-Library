function F = finalTest(root, stage)
%FINALTEST  The final test of CROSS_BASELINE_RULES2.md / FROZEN.md. Run ONCE per stage ("final" then "seen"); thresholds from all dev quiet tiles; reports by class and by recording.
arguments
    root (1,1) string
    stage (1,1) string {mustBeMember(stage, ["final" "seen" "dev"])}
end
outDir = fullfile(fileparts(mfilename('fullpath')), 'results');
if stage == "dev", outDir = fullfile(tempdir, 'cross_baseline2', 'dryrun'); if ~isfolder(outDir), mkdir(outDir); end, end      % "dev" is a dry run of this code on the development recordings
lock = fullfile(outDir, "final_" + stage + "_DONE.txt");
if stage ~= "dev" && isfile(lock), error('finalTest:alreadyRun', 'The %s stage was already scored once (%s). The final test is run once.', stage, lock); end
D = tileData(root);  R = D.R;  T = D.T;
mk = @(n, ty, bd, pl, bs, pe, zn, mi) struct('name', n, 'type', ty, 'band', bd, 'pool', pl, 'base', bs, 'persist', pe, 'zones', zn, 'mirror', mi, 'band2', 0, 'dp', 0);
V = [mk("v0", "classic", 1, "mean", false, 1, 1, false), mk("B", "classic", 1, "max", false, 1, 1, false), mk("v0+Base", "classic", 1, "mean", true, 1, 1, false), ...
     mk("B+Base", "classic", 1, "max", true, 1, 1, false), mk("B+Base(2-200)", "classic", 2, "max", true, 1, 1, false), ...
     mk("frozen", "ratio", 2, "max", true, 5, 4, false), mk("frozen+mirror", "ratio", 2, "max", true, 5, 4, true)];
ScDev = tileScores(D, "dev", V);
Sc = tileScores(D, stage, V);
Rp = tileReport(D, Sc, V, stage, Pool=ScDev);
S = Rp.summary;  S.stage = repmat(stage, height(S), 1);
disp(S(:, {'variant','copy','units','detRate','detLo','detHi','foundRate','foundLo','foundHi','nearRate','chanceNear','quietTiles','alarms','faRate','faPerHourPer300ch','auc','aucLo','aucHi'}));
% by class and by recording, either copy
U = Rp.units;  uu = D.U(U.unit, :);  key = string(uu.rec) + "_" + string(uu.curve) + "_" + string(uu.piece);
E = table();  
for v = 1:numel(V)
    m = U.variant == v;  [g, ia, ic] = unique(key(m));  um = U(m, :);
    f = accumarray(ic, um.found, [], @max);  d = accumarray(ic, um.detected, [], @max);  n = accumarray(ic, um.near, [], @max);
    ds = accumarray(ic, um.dist, [], @min);  ch = accumarray(ic, um.chance, [], @(x) 1 - prod(1 - x));
    rc = accumarray(ic, um.rec, [], @(x) x(1));  cl = um.class(ia);
    E = [E; table(repmat(V(v).name, numel(g), 1), rc, cl, logical(f), logical(d), logical(n), ds, ch, 'VariableNames', {'variant','rec','class','found','detected','near','dist','chance'})]; %#ok<AGROW>
end
E.recording = extractBefore(R.name(E.rec), "_20");
byClass = groupsummary(E, {'variant', 'class'}, {'sum', 'mean'}, {'found', 'detected', 'near', 'chance'});
byRec = groupsummary(E, {'variant', 'recording'}, {'sum', 'mean'}, {'found', 'detected', 'near', 'chance'});
Ed = E(E.detected & isfinite(E.dist), :);  posErr = groupsummary(Ed, 'variant', {'median', @(x) quantile(x, 0.25), @(x) quantile(x, 0.75)}, 'dist');
% scan over whole recordings: every tile of every piece of the stage; alarm shares by tile kind
sc = Sc;  sc.kind = T.kind(sc.tile);  sc.hid = T.hiddenShare(sc.tile);  sc.rec = T.rec(sc.tile);  sc.edge = T.edge(sc.tile);
th = zeros(height(sc), 1);
for v = 1:numel(V)
    q = Rp.quiet(Rp.quiet.variant == v, :);  m = find(sc.variant == v);
    thr = accumarray(q.rec, q.threshold, [height(R) 1], @max);  nz = V(v).zones;
    zo = min(nz, 1 + floor((T.c0(sc.tile(m)) + 150 - 1) ./ (R.nch(T.rec(sc.tile(m))) / nz)));
    pool = ScDev(ScDev.variant == v, :);  pool = pool(T.kind(pool.tile) == "quiet" & T.hiddenShare(pool.tile) <= 0.05 & ~T.edge(pool.tile), :);
    zp = min(nz, 1 + floor((T.c0(pool.tile) + 150 - 1) ./ (R.nch(T.rec(pool.tile)) / nz)));
    tz = zeros(nz, 1);
    for z = 1:nz, pq = pool.score(zp == z);  if numel(pq) < 19, pq = pool.score; end, s = sort(pq);  tz(z) = s(min(numel(s), ceil((numel(s) + 1) * 0.95))); end
    th(m) = tz(zo);
end
sc.alarm = sc.score > th;  sc.cls = repmat("hiddenOrLabelBusy", height(sc), 1);
sc.cls(sc.kind == "quiet" & sc.hid <= 0.05 & ~sc.edge) = "quiet";  sc.cls(sc.kind == "event") = "event tile";
scan = groupsummary(sc, {'variant', 'cls'}, 'mean', 'alarm');
writetable(S, fullfile(outDir, "final_" + stage + "_summary.csv"));  writetable(byClass, fullfile(outDir, "final_" + stage + "_by_class.csv"));
writetable(byRec, fullfile(outDir, "final_" + stage + "_by_recording.csv"));  writetable(posErr, fullfile(outDir, "final_" + stage + "_position_error.csv"));
writetable(scan, fullfile(outDir, "final_" + stage + "_scan.csv"));  writetable(E, fullfile(outDir, "final_" + stage + "_events.csv"));
if stage ~= "dev", fid = fopen(lock, 'w');  fprintf(fid, 'scored once (stage %s); do not run again\n', stage);  fclose(fid); end
F = struct('S', S, 'byClass', byClass, 'byRec', byRec, 'posErr', posErr, 'scan', scan, 'E', E, 'Rp', Rp);
end
