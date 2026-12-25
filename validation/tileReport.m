function Rp = tileReport(D, Sc, variants, stage, opts)
%TILEREPORT  Threshold, detection, position, chance level, false alarms per hour, AUC and intervals for one stage (CROSS_BASELINE_RULES2.md section 5).
%   Rp = tileReport(D, Sc, variants, "dev", Pool=ScDev)   Pool: scores (table of tileScores for dev) that give the quiet pool; for stage "dev" every recording uses the pool of the OTHER dev recordings.
%   Quiet = tile kind "quiet" and hiddenShare <= Hid (0.05 primary, 0.20 tolerant) and not an event tile. Threshold: ceil((n+1)*0.95)-th smallest quiet score.
%   Returns Rp.units (one row per unit curve x piece x copy and variant: detected, found within 10 m, distance, chance), Rp.summary, Rp.quiet.
arguments
    D (1,1) struct
    Sc table
    variants (1,:) struct
    stage (1,1) string
    opts.Pool table = table()
    opts.Hid (1,1) double = 0.05
    opts.Tol (1,1) double = 10
    opts.Seed (1,1) double = 11
end
R = D.R;  T = D.T;  U = D.U;  sp = R.spacing(1);
if isempty(opts.Pool), pool = Sc; else, pool = opts.Pool; end
isQ = @(t) T.kind(t) == "quiet" & T.hiddenShare(t) <= opts.Hid & ~T.edge(t);
rowsU = {};  rowsQ = {};
for v = 1:numel(variants)
    s = Sc(Sc.variant == v, :);  ps = pool(pool.variant == v, :);  ps = ps(isQ(ps.tile), :);
    % threshold per scored recording: pool = quiet tiles of the dev recordings other than the scored one (stage dev), or all dev quiet tiles
    recs = unique(T.rec(s.tile)).';
    nz = 1;  if isfield(variants, 'zones') && ~isempty(variants(v).zones), nz = variants(v).zones; end
    zoneOf = @(t) min(nz, 1 + floor((T.c0(t) + 150 - 1) ./ (R.nch(T.rec(t)) / nz)));
    thr = nan(height(R), nz);  zp = zoneOf(ps.tile);
    for q = recs
        for z = 1:nz
            pq = ps.score(T.rec(ps.tile) ~= q & zp == z);  n = numel(pq);
            if n < 19, pq = ps.score(T.rec(ps.tile) ~= q);  n = numel(pq);  end        % too few quiet tiles in the zone: the whole-cable threshold
            if n < 19, continue, end
            srt = sort(pq);  thr(q, z) = srt(min(n, ceil((n + 1) * 0.95)));
        end
    end
    thrOf = @(t) thr(sub2ind(size(thr), T.rec(t), zoneOf(t)));
    % quiet scores of the scored stage
    sq = s(isQ(s.tile), :);
    for i = 1:height(sq)
        q = T.rec(sq.tile(i));  th = thrOf(sq.tile(i));  rowsQ(end+1, :) = {v, sq.tile(i), q, sq.score(i), th, sq.score(i) > th}; %#ok<AGROW>
    end
    for u = 1:height(U)
        if isnan(U.tile(u)) || R.role2(U.rec(u)) ~= stage, continue, end
        t = U.tile(u);  i = find(s.tile == t, 1);  if isempty(i), continue, end
        q = U.rec(u);  pth = D.paths{U.path(u)};  wr = R.wr(q);  c0 = T.c0(t);
        k = s.k(i);  ch = c0 + k - 1;  b = s.block(i);
        allowed = (c0 + 8):(c0 + 291);
        near = @(pp, chn) min(abs(chn - pp(:, 2))) * sp;
        if b == 0
            dist = near(pth, ch);  chance = mean(arrayfun(@(c) near(pth, c), allowed) <= opts.Tol);
        else
            r1 = (b - 1) * wr / 16 - wr / 8;  r2 = b * wr / 16 + wr / 8;          % block +-1 s (wr/8 rows = 1 s)
            inb = pth(:, 1) >= r1 & pth(:, 1) <= r2;
            if any(inb), dist = near(pth(inb, :), ch); else, dist = Inf; end
            sh = zeros(1, 16);
            for bb = 1:16
                ib = pth(:, 1) >= (bb - 1) * wr / 16 - wr / 8 & pth(:, 1) <= bb * wr / 16 + wr / 8;
                if any(ib), sh(bb) = mean(arrayfun(@(c) near(pth(ib, :), c), allowed) <= opts.Tol); end
            end
            chance = mean(sh);
        end
        th = thrOf(t);  rowsU(end+1, :) = {v, u, t, q, U.class(u), U.copy(u), s.score(i), th, s.score(i) > th, dist, dist <= opts.Tol, chance}; %#ok<AGROW>
    end
end
Uo = cell2table(rowsU, 'VariableNames', {'variant', 'unit', 'tile', 'rec', 'class', 'copy', 'score', 'threshold', 'detected', 'dist', 'near', 'chance'});
Qo = cell2table(rowsQ, 'VariableNames', {'variant', 'tile', 'rec', 'score', 'threshold', 'alarm'});
Uo.found = Uo.detected & Uo.near;  Uo.name = string({variants(Uo.variant).name}).';  Qo.name = string({variants(Qo.variant).name}).';
Rp = struct('units', Uo, 'quiet', Qo, 'variants', {variants}, 'Hid', opts.Hid);
Rp.summary = summarise(Rp, D, opts);
end

function S = summarise(Rp, D, opts)
rng(opts.Seed);  U = Rp.units;  Q = Rp.quiet;  R = D.R;  rows = {};
for v = 1:numel(Rp.variants)
    for cp = ["direct" "mirror" "either"]
        u = U(U.variant == v, :);
        if cp == "either"
            % an event (curve x piece) is found if either copy is found: the max over the two units that share (rec, curve, piece)
            uu = D.U(u.unit, :);  key = string(uu.rec) + "_" + string(uu.curve) + "_" + string(uu.piece);
            [g, ~, ic] = unique(key);  f = accumarray(ic, u.found, [], @max);  d = accumarray(ic, u.detected, [], @max);  nr = accumarray(ic, u.near, [], @max);
            cl = accumarray(ic, 1:numel(ic), [], @(ix) {u.class(ix(1))});  rc = accumarray(ic, u.rec, [], @(x) x(1));
            ch = accumarray(ic, u.chance, [], @(x) 1 - prod(1 - x));
            w = table(rc, string(vertcat(cl{:})), logical(f), logical(d), logical(nr), ch, 'VariableNames', {'rec', 'class', 'found', 'detected', 'near', 'chance'});
        else
            w = u(u.copy == cp, :);
        end
        n = height(w);  if n == 0, continue, end
        q = Q(Q.variant == v & ~isnan(Q.threshold), :);
        [ph, lo, hi] = wl(sum(w.found), n);  [pd, dlo, dhi] = wl(sum(w.detected), n);
        [pn, nlo, nhi] = wl(sum(w.near), n);  [pf, flo, fhi] = wl(sum(q.alarm), max(1, height(q)));
        auc = aucOf(w, q, D, R, cp, U, v);
        rows(end+1, :) = {Rp.variants(v).name, cp, n, sum(w.detected), pd, dlo, dhi, sum(w.found), ph, lo, hi, pn, nlo, nhi, mean(w.chance), height(q), sum(q.alarm), pf, flo, fhi, pf * 450, auc(1), auc(2), auc(3)}; %#ok<AGROW>
    end
end
S = cell2table(rows, 'VariableNames', {'variant', 'copy', 'units', 'detected', 'detRate', 'detLo', 'detHi', 'found', 'foundRate', 'foundLo', 'foundHi', 'nearRate', 'nearLo', 'nearHi', 'chanceNear', 'quietTiles', 'alarms', 'faRate', 'faLo', 'faHi', 'faPerHourPer300ch', 'auc', 'aucLo', 'aucHi'});
S.variant = string(S.variant);  S.copy = string(S.copy);
end

function a = aucOf(w, q, D, R, cp, U, v)
%AUC of unit scores against quiet scores; interval: bootstrap over recordings (resampling the recordings that contribute).
us = U(U.variant == v & (cp == "either" | U.copy == cp), :);  if cp == "either", us = U(U.variant == v, :); end
x = us.score;  y = q.score;  a0 = mw(x, y);
recs = unique([us.rec; q.rec]);  B = zeros(300, 1);
for b = 1:300
    rs = recs(randi(numel(recs), numel(recs), 1));  xs = [];  ys = [];
    for r = rs.', xs = [xs; us.score(us.rec == r)]; ys = [ys; q.score(q.rec == r)]; end %#ok<AGROW>
    if isempty(xs) || isempty(ys), B(b) = NaN; else, B(b) = mw(xs, ys); end
end
a = [a0, quantile(B(~isnan(B)), 0.025), quantile(B(~isnan(B)), 0.975)];
end

function a = mw(x, y)
if isempty(x) || isempty(y), a = NaN; return, end
a = mean(mean(x(:) > y(:).')) + 0.5 * mean(mean(x(:) == y(:).'));
end

function [p, lo, hi] = wl(k, n)
ci = dasim.internal.wilson(k, n);  p = k / n;  lo = ci(1);  hi = ci(2);
end
