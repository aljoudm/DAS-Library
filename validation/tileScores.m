function Sc = tileScores(D, stage, variants, opts)
%TILESCORES  Score every tile (300 channels, step 100, every 8 s piece) of the recordings of one stage, for a list of detector variants (CROSS_BASELINE_RULES2.md). Nothing from other stages is read.
%   Sc = tileScores(D, "dev", variants)     stage "dev" | "seen" | "final". The baselines of a recording are made from the quiet (channel, piece) entries of the DEV recordings of the same day
%   other than the scored recording (so a dev recording never uses itself, and seen/final recordings never use their own data nor any other non-dev recording).
%   variants: struct array, fields (missing ones default):
%     name, band (1 = 8-200, 2 = 2-200, 3 = 8-60 Hz), pool ("mean" = whole piece | "max" = 0.5 s blocks), base (logical), type ("classic" | "z" | "ratio")
%     type "ratio": the classic evidence log(E/E0 / its median over the cable) as a field, so persist/dp/mirror/band2 can be used with it.
%     type "z": per-channel z = (log block energy - median)/MAD of the quiet blocks of that channel, smoothed over 5 channels; score = max.
%       band2 (second band, evidence = max of the two z), persist (blocks that must agree: 1 = off, 3 = mean over 3 blocks), dp (maximum channel step per block of a path; 0 = off),
%       mirror (true: z(c) and z(S0 - c) are added/sqrt(2) before the score; for cables that return along their own route)
%   Sc columns: tile, variant, score, k (channel in the tile 1..300), block (0 for pool "mean").
arguments
    D (1,1) struct
    stage (1,1) string {mustBeMember(stage, ["dev" "seen" "final"])}
    variants (1,:) struct
    opts.Cache (1,1) string = ""
end
if opts.Cache ~= "" && isfile(opts.Cache), Sc = load(opts.Cache).Sc; return, end
R = D.R;  T = D.T;
dflt = struct('band2', 0, 'persist', 1, 'dp', 0, 'mirror', false, 'type', "classic", 'pool', "max", 'base', true, 'band', 1);
for v = 1:numel(variants)
    for f = fieldnames(dflt).', if ~isfield(variants, f{1}) || isempty(variants(v).(f{1})), variants(v).(f{1}) = dflt.(f{1}); end, end
end
bcache = containers.Map();  rows = zeros(0, 5);
for q = find(R.role2 == stage).'
    for p = 1:R.nP(q)
        tl = find(T.rec == q & T.piece == p).';  nch = R.nch(q);
        for v = 1:numel(variants)
            V = variants(v);  F = {};
            for bd = unique([V.band, V.band2(V.band2 > 0)])
                key = sprintf('%d|%d', q, bd);
                if ~isKey(bcache, key), bcache(key) = makeBaseline(D, q, bd); end
            end
            if V.type ~= "classic"
                Z = zField(D.blk{q}{p}, bcache, q, V.band, V.type);
                if V.band2 > 0, Z = max(Z, zField(D.blk{q}{p}, bcache, q, V.band2, V.type)); end
                if V.mirror, Z = mirrorCombine(Z, R.S0(q)); end
                Z = movmean(Z, 5, 1);
                if V.persist > 1, Z = movmean(Z, V.persist, 2); end
            end
            for i = tl
                ch = T.c0(i):(T.c0(i) + 299);
                if V.type == "classic"
                    Eb = double(D.blk{q}{p}(ch, :, V.band));  base = [];
                    if V.base, base = bcache(sprintf('%d|%d', q, V.band)); end
                    [sc, k, b] = scoreClassic(Eb, base, ch, V);
                else
                    [sc, k, b] = scoreZ(Z(ch, :), V);
                end
                rows(end+1, :) = [i, v, sc, k, b]; %#ok<AGROW>
            end
        end
    end
end
Sc = array2table(rows, 'VariableNames', {'tile', 'variant', 'score', 'k', 'block'});
Sc.name = string({variants(Sc.variant).name}).';
if opts.Cache ~= "", save(opts.Cache, 'Sc'); end
end

function Z = zField(B, bcache, q, band, type)
base = bcache(sprintf('%d|%d', q, band));
if type == "ratio"        % log of (energy / quiet energy of the channel) divided by the median over the cable of the same block: the classic evidence, as a field
    E0 = max(base.E0, 0.01 * median(base.E0));  Rt = double(B(:, :, band)) ./ E0;  Z = log(Rt ./ median(Rt, 1) + 1e-12);
    return
end
Lm = base.Lmed;  Ls = max(base.Lmad, 0.25 * median(base.Lmad));
Z = (log(double(B(:, :, band)) + 1e-12) - Lm) ./ Ls;
end

function Zc = mirrorCombine(Z, S0)
nch = size(Z, 1);  c = (1:nch).';  pc = S0 - c;  ok = pc >= 1 & pc <= nch;
Zc = Z;  Zc(ok, :) = (Z(ok, :) + Z(pc(ok), :)) / sqrt(2);
end

function [sc, k, b] = scoreClassic(Eb, base, ch, V)
ed = 8;  ok = (ed + 1):numel(ch);  ok = ok(ok <= numel(ch) - ed);
if ~isempty(base)
    E0 = max(base.E0(ch), 0.01 * median(base.E0(ch)));  Eb = Eb ./ E0;
end
if V.pool == "mean"
    En = mean(Eb, 2);  Es = movmean(En, 5).';  [mx, k1] = max(Es(ok));  sc = mx / median(En);  k = ok(k1);  b = 0;
else
    sk = zeros(1, size(Eb, 2));  kk = sk;
    for bb = 1:size(Eb, 2)
        Es = movmean(Eb(:, bb), 5).';  [m1, k1] = max(Es(ok));  sk(bb) = m1 / median(Eb(:, bb));  kk(bb) = k1;
    end
    [sc, b] = max(sk);  k = ok(kk(b));
end
end

function [sc, k, b] = scoreZ(Zs, V)
ed = 8;  ok = (ed + 1):(size(Zs, 1) - ed);  Zo = Zs(ok, :);
if V.dp > 0
    A = max(Zo, 0);  [n, nb] = size(A);  Vt = zeros(n, nb);  pre = zeros(n, nb);  Vt(:, 1) = A(:, 1);
    for t = 2:nb
        for c = 1:n
            lo = max(1, c - V.dp);  hi = min(n, c + V.dp);  [m, j] = max(Vt(lo:hi, t - 1));
            Vt(c, t) = A(c, t) + m;  pre(c, t) = lo + j - 1;
        end
    end
    [sc, c] = max(Vt(:, nb));  sc = sc / sqrt(nb);  path = zeros(1, nb);  path(nb) = c;
    for t = nb:-1:2, path(t - 1) = pre(path(t), t); end
    [~, b] = max(A(sub2ind(size(A), path, 1:nb)));  k = ok(path(b));
else
    [m, idx] = max(Zo(:));  [c, b] = ind2sub(size(Zo), idx);  sc = m;  k = ok(c);
end
end

function base = makeBaseline(D, S, band)
%MAKEBASELINE  Quiet energy of every channel from the quiet (channel, piece) entries of the dev recordings of the same day other than S: E0 = median of the piece mean energy,
%   Lmed / Lmad = median and MAD of the log block energy. Channels without any quiet entry get the median over the cable (counted in base.filled).
R = D.R;  ok = find(R.day == R.day(S) & R.role2 == "dev" & (1:height(R)).' ~= S).';
nch = R.nch(S);  Em = nan(nch, 0);  Lg = nan(nch, 0);
for q = ok
    for p = 1:R.nP(q)
        qm = D.quietEntry{q}(1:min(nch, R.nch(q)), p);
        if ~any(qm), continue, end
        B = double(D.blk{q}{p}(1:nch, :, band));
        e = mean(B, 2);  e(~qm) = NaN;  Em(:, end+1) = e; %#ok<AGROW>
        l = log(B + 1e-12);  l(~qm, :) = NaN;  Lg = [Lg, l]; %#ok<AGROW>
    end
end
E0 = median(Em, 2, 'omitnan');  Lmed = median(Lg, 2, 'omitnan');  Lmad = 1.4826 * median(abs(Lg - Lmed), 2, 'omitnan');
miss = isnan(E0);  E0(miss) = median(E0, 'omitnan');  Lmed(miss) = median(Lmed, 'omitnan');  Lmad(miss) = median(Lmad, 'omitnan');
base = struct('E0', E0, 'Lmed', Lmed, 'Lmad', Lmad, 'filled', sum(miss), 'entries', size(Em, 2));
end
