function G = finalGroups(root)
%FINALGROUPS  Two checks of the final test, NO new tuning and no new scoring (Part 2 of the task): the scores of tileScores/tileReport are recomputed with the SAME frozen variants
%   (FROZEN.md) and compared with the saved final_final_summary.csv (counts must agree, else error); then
%   (1) where are the quiet tiles (channel range) next to the event tiles, per recording and for dev/final;
%   (2) the final test in two groups: A = manipulation + openingclosing, B = longboard + longboardroad + regularshit; v0 etc. by group with a bootstrap over labelled CURVES (clusters), 4000 resamples.
arguments, root (1,1) string = string(getenv("DASIM_BRNO_DIR")), end
outDir = fullfile(fileparts(mfilename('fullpath')), 'results');
D = tileData(root);  R = D.R;  T = D.T;
mk = @(n, ty, bd, pl, bs, pe, zn, mi) struct('name', n, 'type', ty, 'band', bd, 'pool', pl, 'base', bs, 'persist', pe, 'zones', zn, 'mirror', mi, 'band2', 0, 'dp', 0);
V = [mk("v0", "classic", 1, "mean", false, 1, 1, false), mk("B", "classic", 1, "max", false, 1, 1, false), mk("v0+Base", "classic", 1, "mean", true, 1, 1, false), ...
     mk("B+Base", "classic", 1, "max", true, 1, 1, false), mk("B+Base(2-200)", "classic", 2, "max", true, 1, 1, false), ...
     mk("frozen", "ratio", 2, "max", true, 5, 4, false), mk("frozen+mirror", "ratio", 2, "max", true, 5, 4, true)];
ScDev = tileScores(D, "dev", V);  Sc = tileScores(D, "final", V);
Rp = tileReport(D, Sc, V, "final", Pool=ScDev);
S0 = readtable(fullfile(outDir, 'final_final_summary.csv'));  S = Rp.summary;
if ~isequal(S.found, S0.found) || ~isequal(S.units, S0.units) || ~isequal(S.detected, S0.detected), error('finalGroups:mismatch', 'Recomputed counts differ from the saved final test: stop.'); end
fprintf('recomputed final test agrees with final_final_summary.csv (found, detected, units for all %d rows)\n', height(S));
% ---- (1) places of the quiet tiles
isQ = T.kind == "quiet" & T.hiddenShare <= 0.05 & ~T.edge;
rows = {};
for q = 1:height(R)
    tq = find(T.rec == q & isQ);  qc = unique(T.c0(tq));                           % start channels of quiet tiles (any piece)
    uq = find(D.U.rec == q & ~isnan(D.U.tile));  ev = unique(D.U.tile(uq));
    evc = [];  if ~isempty(ev), evc = [min(D.U.lo(uq)) max(D.U.hi(uq))]; end
    pq = [];  if ~isempty(tq), pq = [min(T.c0(tq)) max(T.c0(tq) + 299)]; end
    ovl = 0;  if ~isempty(tq) && ~isempty(evc), ovl = mean(arrayfun(@(i) any(T.c0(tq(i)) <= evc(2) & T.c0(tq(i)) + 299 >= evc(1)), 1:numel(tq))); end
    rows(end+1, :) = {R.name(q), R.role2(q), R.nch(q), numel(tq), numel(qc), iff(pq, 1), iff(pq, 2), numel(uq), iff(evc, 1), iff(evc, 2), ovl}; %#ok<AGROW>
end
Pl = cell2table(rows, 'VariableNames', {'recording','role','channels','quietTiles','quietStarts','quietFrom','quietTo','eventUnits','eventFrom','eventTo','quietShareOverlappingEventRange'});
Pl.recording = extractBefore(Pl.recording, "_20");
writetable(Pl, fullfile(outDir, 'quiet_places.csv'));  disp(Pl);
% pooled: centre channel of quiet tiles of the dev pool and of the final quiet tiles against centre channel of event units of the final recordings
cq = @(role) arrayfun(@(t) T.c0(t) + 150, find(isQ & ismember(T.rec, find(R.role2 == role))));
cent = @(role) (D.U.lo(R.role2(D.U.rec) == role & ~isnan(D.U.tile)) + D.U.hi(R.role2(D.U.rec) == role & ~isnan(D.U.tile))) / 2;
fprintf('centre channel quantiles [5 25 50 75 95]: dev quiet %s | final quiet %s | final events %s | dev events %s\n', mat2str(round(quantile(cq("dev"), [.05 .25 .5 .75 .95]))), mat2str(round(quantile(cq("final"), [.05 .25 .5 .75 .95]))), mat2str(round(quantile(cent("final"), [.05 .25 .5 .75 .95]))), mat2str(round(quantile(cent("dev"), [.05 .25 .5 .75 .95]))));
% ---- (2) two groups, bootstrap over curves
U = Rp.units;  uu = D.U(U.unit, :);  key = string(uu.rec) + "_" + string(uu.curve) + "_" + string(uu.piece);  ckey = string(uu.rec) + "_" + string(uu.curve);
rn = extractBefore(R.name(U.rec), "_20");  grp = repmat("A manipulation+openingclosing", height(U), 1);  grp(ismember(rn, ["longboard" "longboardroad" "regularshit"])) = "B longboard+longboardroad+regularshit";
rows = {};  rng(5);
for v = 1:numel(V)
    m = U.variant == v;  [~, ia, ic] = unique(key(m));  um = U(m, :);
    f = accumarray(ic, um.found, [], @max);  d = accumarray(ic, um.detected, [], @max);  cl = ckey(m);  cl = cl(ia);  gg = grp(m);  gg = gg(ia);  rr = rn(m);  rr = rr(ia);
    for g = [unique(gg).' "all"]
        sel = gg == g;  if g == "all", sel = true(size(gg)); end
        [uc, ~, ci] = unique(cl(sel));  fs = f(sel);  ds = d(sel);  nc = numel(uc);
        kf = accumarray(ci, fs);  kd = accumarray(ci, ds);  nn = accumarray(ci, 1);
        bf = zeros(4000, 1);  bd = bf;
        for b = 1:4000, ix = randi(nc, nc, 1);  bf(b) = sum(kf(ix)) / sum(nn(ix));  bd(b) = sum(kd(ix)) / sum(nn(ix)); end
        wf = dasim.internal.wilson(sum(fs), sum(sel));
        rows(end+1, :) = {V(v).name, g, sum(sel), nc, sum(fs), sum(fs) / sum(sel), quantile(bf, 0.025), quantile(bf, 0.975), wf(1), wf(2), sum(ds) / sum(sel), quantile(bd, 0.025), quantile(bd, 0.975)}; %#ok<AGROW>
    end
end
G = cell2table(rows, 'VariableNames', {'variant','group','units','curves','found','foundRate','foundLoCurves','foundHiCurves','foundLoWilson','foundHiWilson','detRate','detLoCurves','detHiCurves'});
G.variant = string(G.variant);  G.group = string(G.group);
writetable(G, fullfile(outDir, 'final_groups.csv'));  disp(G(:, {'variant','group','units','curves','found','foundRate','foundLoCurves','foundHiCurves','detRate'}));
end
function v = iff(x, i), if isempty(x), v = NaN; else, v = x(i); end, end
