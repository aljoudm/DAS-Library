function Sc = tileScores(D, stage, variants, opts)
%TILESCORES  Score every tile (300 channels, step 100, every 8 s piece) of the recordings of one stage, for a list of detector variants (CROSS_BASELINE_RULES2.md). Nothing from other stages is read.
%   Sc = tileScores(D, "dev", variants)     stage "dev" | "seen" | "final". The baselines of a recording are made from the quiet (channel, piece) entries of the DEV recordings of the same day
%   other than the scored recording (so a dev recording never uses itself, and seen/final recordings never use their own data nor any other non-dev recording).
%   variants: struct array with fields name, band (1 = 8-200, 2 = 2-200, 3 = 8-60 Hz), pool ("mean" = whole piece | "max" = 0.5 s blocks), base (logical), type ("classic" | ...)
%   Sc columns: tile, variant, score, k (channel in the tile 1..300), block (0 for pool "mean").
arguments
    D (1,1) struct
    stage (1,1) string {mustBeMember(stage, ["dev" "seen" "final"])}
    variants (1,:) struct
    opts.Cache (1,1) string = ""
end
if opts.Cache ~= "" && isfile(opts.Cache), Sc = load(opts.Cache).Sc; return, end
R = D.R;  T = D.T;  tiles = find(R.role2(T.rec) == stage).';
bcache = containers.Map();  rows = zeros(0, 5);  names = strings(0, 1);
for i = tiles
    q = T.rec(i);  p = T.piece(i);  ch = T.c0(i):(T.c0(i) + 299);
    for v = 1:numel(variants)
        V = variants(v);
        Eb = double(D.blk{q}{p}(ch, :, V.band));
        base = [];
        if V.base
            key = sprintf('%d|%d', q, V.band);
            if ~isKey(bcache, key), bcache(key) = makeBaseline(D, q, V.band); end
            base = bcache(key);
        end
        [sc, k, b] = scoreTile(Eb, base, ch, V);
        rows(end+1, :) = [i, v, sc, k, b]; %#ok<AGROW>
    end
end
Sc = array2table(rows, 'VariableNames', {'tile', 'variant', 'score', 'k', 'block'});
Sc.name = string({variants(Sc.variant).name}).';
if opts.Cache ~= "", save(opts.Cache, 'Sc'); end
end

function [sc, k, b] = scoreTile(Eb, base, ch, V)
ed = 8;  ok = (ed + 1):(numel(ch) - ed);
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
