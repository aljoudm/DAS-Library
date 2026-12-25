function Sc = crossScore(root, opts)
%CROSSSCORE  Scores of the cross-recording baseline study (CROSS_BASELINE_RULES.md). One row per window x allowed-recording set x detector.
%   Sc = crossScore(root, Set="dev", Detectors=[...], Tag="p2")  Set "dev" or "locked" (locked windows are only read when Set="locked"; run each locked tag ONCE).
%   Windows: event windows and old quiet windows of detectorStudyV2 (cached), and the matched quiet windows (pieces). For a window of recording S and a test
%   recording R the baseline uses the quiet pieces of the same day except S and R (Mode "all"), or additionally only recordings that started earlier than S (Mode "earlier").
%   Detectors: v0, B (no baseline), v0+Base, B+Base, B+Base(2-200), B+Base(8-60), Line+Base.
arguments
    root (1,1) string
    opts.Set (1,1) string {mustBeMember(opts.Set, ["dev" "locked"])} = "dev"
    opts.Detectors (1,:) string = ["v0" "B" "v0+Base" "B+Base" "B+Base(2-200)" "B+Base(8-60)" "Line+Base"]
    opts.Tag (1,1) string = "p2"
    opts.Dir (1,1) string = fullfile(tempdir, 'cross_baseline')
end
outFile = fullfile(opts.Dir, "scores_" + opts.Set + "_" + opts.Tag + ".mat");
if isfile(outFile), Sc = load(outFile).Sc; return, end
C = crossSetup(root);  R = C.rec;  nR = height(R);  M = C.M;  W = C.W;
% band energies (NaN where not quiet) of the pieces, per recording
Eq = cell(nR, 1);
for q = 1:nR
    Eq{q} = nan(R.nch(q), R.nP(q), 3);
    for p = 1:R.nP(q)
        f = matfile(fullfile(opts.Dir, sprintf('piece_%02d_%02d.mat', q, p)));
        E = f.E;
        for b = 1:3, e = E(:, b);  e(~C.quiet{q}(:, p)) = NaN;  Eq{q}(:, p, b) = e; end
    end
end
% window list
wins = struct('kind', {}, 'id', {}, 'rec', {}, 'c0', {}, 'role', {});
for i = 1:height(M)
    q = find(R.name == M.recording(i));
    if opts.Set == "dev" && M.role(i) ~= "dev", continue, end
    if opts.Set == "locked" && M.role(i) ~= "locked", continue, end
    kind = "old";  if M.kind(i) == "event", kind = "event"; end
    wins(end+1) = struct('kind', kind, 'id', i, 'rec', q, 'c0', W.c0(i), 'role', M.role(i)); %#ok<AGROW>
end
for j = 1:height(C.matched)
    if C.matched.role(j) ~= opts.Set, continue, end
    wins(end+1) = struct('kind', "matched", 'id', j, 'rec', C.matched.rec(j), 'c0', C.matched.c0(j), 'role', C.matched.role(j)); %#ok<AGROW>
end
bands = [8 200; 2 200; 8 60];
want = opts.Detectors;
rows = {};  t0 = tic;
for w = 1:numel(wins)
    wi = wins(w);  S = wi.rec;  ch = wi.c0:(wi.c0 + 299);
    sp = R.spacing(S);
    if wi.kind == "matched"
        pf = matfile(fullfile(opts.Dir, sprintf('piece_%02d_%02d.mat', S, C.matched.piece(wi.id))));
        X = double(pf.X(ch, :));
    else
        X = double(load(M.file(wi.id)).X);
    end
    z = (0:299) * sp;  out = struct('dL', X, 'z', z, 'fs', 500);
    % energies per band (independent of the baseline)
    En = cell(1, 3);  Ebk = cell(1, 3);
    for b = 1:3
        if b == 2 && ~any(contains(want, "2-200")), continue, end
        if b == 3 && ~any(contains(want, "8-60")), continue, end
        [En{b}, Ebk{b}] = energies(X, bands(b, :));
    end
    % exclusions R: events and locked windows only R = S; dev quiet windows every R
    if wi.kind == "event" || opts.Set == "locked", Rset = S; else, Rset = 1:nR; end
    done = containers.Map();
    for r = Rset
        for mode = ["all" "earlier"]
            ok = R.day == R.day(S) & (1:nR).' ~= S & (1:nR).' ~= r;
            if mode == "earlier", ok = ok & R.stamp < R.stamp(S); end
            key = char(mode + "|" + strjoin(string(find(ok).'), ","));
            if isKey(done, key), res = done(key); else, res = oneSet(find(ok).', Eq, ch, En, Ebk, want, z); done(key) = res; end
            for d = 1:numel(res.name)
                rows(end+1, :) = {opts.Set, wi.kind, wi.id, S, r, mode, res.name(d), res.kept, res.nLow, res.nFilled, res.score(d), res.pos(d)}; %#ok<AGROW>
            end
        end
    end
    if mod(w, 20) == 0, fprintf('crossScore %s %s: window %d/%d (%.0f s)\n', opts.Set, opts.Tag, w, numel(wins), toc(t0)); end
end
Sc = cell2table(rows, 'VariableNames', {'set','kind','window','rec','testRec','mode','detector','kept','channelsBelow3','filled','score','position'});
for v = ["set" "kind" "mode" "detector"], Sc.(v) = string(Sc.(v)); end
save(outFile, 'Sc');
end

function res = oneSet(allowed, Eq, ch, En, Ebk, want, z)
        res.name = want;  res.score = nan(1, numel(want));  res.pos = nan(1, numel(want));
        % baseline per band
        E0 = cell(1, 3);  cnt = [];
        for b = 1:3
            P = [];
            for q = allowed, P = [P, Eq{q}(ch, :, b)]; end %#ok<AGROW>
            if isempty(P), cnt = zeros(300, 1); E0{b} = nan(1, 300); continue, end
            if b == 1, cnt = sum(~isnan(P), 2); end
            E0{b} = median(P, 2, 'omitnan').';
        end
        if isempty(allowed), cnt = zeros(300, 1); end
        valid = cnt >= 3;  res.nLow = sum(~valid);  res.nFilled = res.nLow;  res.kept = res.nLow <= 15;
        if ~res.kept || ~any(valid), res.kept = false; return, end
        for b = 1:3
            e = E0{b};  e(~valid) = interp1(find(valid), e(valid), find(~valid), 'linear', 'extrap');
            ind = find(~valid);  if ~isempty(ind)
                lo = ind < find(valid, 1, 'first');  hi = ind > find(valid, 1, 'last');
                e(ind(lo)) = e(find(valid, 1, 'first'));  e(ind(hi)) = e(find(valid, 1, 'last'));
            end
            E0{b} = e;
        end
        for d = 1:numel(want)
            switch want(d)
                case "v0",              [res.score(d), res.pos(d)] = scoreV0(En{1}, ones(1, 300), z);
                case "B",               [res.score(d), res.pos(d)] = scoreB(Ebk{1}, ones(1, 300), z);
                case "v0+Base",         [res.score(d), res.pos(d)] = scoreV0(En{1}, flo(E0{1}), z);
                case "B+Base",          [res.score(d), res.pos(d)] = scoreB(Ebk{1}, flo(E0{1}), z);
                case "B+Base(2-200)",   [res.score(d), res.pos(d)] = scoreB(Ebk{2}, flo(E0{2}), z);
                case "B+Base(8-60)",    [res.score(d), res.pos(d)] = scoreB(Ebk{3}, flo(E0{3}), z);
                case "Line+Base",       [res.score(d), res.pos(d)] = lineScoreEb(Ebk{1}, flo(E0{1}), z);
                otherwise, error('crossScore:detector', 'Unknown detector %s.', want(d));
            end
        end
end

function e = flo(e0), e = max(e0, 0.01 * median(e0)); end

function [E, Eb] = energies(X, band)
nb = 250;  nK = floor(size(X, 2) / nb);
Xf = dasim.internal.bandpass(X, 500, band, 2);
E = mean(Xf.^2, 2).';
Eb = squeeze(mean(reshape(Xf(:, 1:nb*nK).^2, size(X, 1), nb, nK), 2));
end

function [sc, pos] = scoreV0(E, E0f, z)
nCh = numel(E);  ok = 9:(nCh - 8);
En = E ./ E0f;  Es = movmean(En, 5);
[mx, k] = max(Es(ok));  sc = mx / median(En);  pos = z(ok(k));
end

function [sc, pos] = scoreB(Eb, E0f, z)
nCh = size(Eb, 1);  ok = 9:(nCh - 8);
Eb = Eb ./ E0f(:);
sk = zeros(1, size(Eb, 2));  kk = sk;
for b = 1:size(Eb, 2)
    Esb = movmean(Eb(:, b).', 5);
    [m1, k1] = max(Esb(ok));  sk(b) = m1 / median(Eb(:, b));  kk(b) = k1;
end
[sc, bb] = max(sk);  pos = z(ok(kk(bb)));
end
