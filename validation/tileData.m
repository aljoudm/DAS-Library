function D = tileData(root)
%TILEDATA  Everything the corrected test needs, labels and block energies only (CROSS_BASELINE_RULES2.md). Cached in tempdir/cross_baseline2/tileData.mat.
%   D.R recordings (role2, S0, day, nch, wr, nP, spacing), D.T tiles (300 channels every 100, per piece; kind, hiddenShare), D.blk{q}{p} [channels x 16 x 3] single, D.quietEntry{q} [channels x pieces] logical,
%   D.units  one row per (curve, piece, copy): the tile that contains the path, its class, direct/mirror, path channels per block (for distances).
f = fullfile(tempdir, 'cross_baseline2', 'tileData.mat');
if isfile(f), D = load(f).D; return, end
C = crossSetup2(root);  R = C.rec;  T = C.tiles;  A = brnoEvents(root, AllFolders=true);
H = load(fullfile(tempdir, 'cross_baseline2', 'hidden_masks.mat'));
nR = height(R);  blk = cell(nR, 1);  qe = cell(nR, 1);
for q = 1:nR
    blk{q} = cell(R.nP(q), 1);  qe{q} = false(R.nch(q), R.nP(q));
    for p = 1:R.nP(q)
        blk{q}{p} = load(fullfile(tempdir, 'cross_baseline2', sprintf('blk_%02d_%02d.mat', q, p))).B;
        qe{q}(:, p) = ~C.busy{q}(:, p) & ~H.hidMask{q}(:, p) & ~(p == 1 || p == R.nP(q));
    end
end
% units: (curve, piece, copy)
rows = {};  paths = {};
for q = 1:nR
    Ar = A(A.recording == R.name(q), :);  wr = R.wr(q);  S0 = R.S0(q);
    for j = 1:height(Ar)
        x = Ar.traj{j}(:);  r = (Ar.ymin(j):Ar.ymax(j)).';
        for p = 1:R.nP(q)
            a = (p - 1) * wr;  in = r >= a & r < a + wr;
            if sum(in) < max(2, wr / 16), continue, end                % at least 0.5 s (one block) of the curve in the piece
            xr = x(in);  rr = r(in) - a;                               % channel of the curve at each row of the piece
            for copy = ["direct" "mirror"]
                xc = xr;  if copy == "mirror", xc = S0 - xr; end
                if any(xc < 1 | xc > R.nch(q)), keep = xc >= 1 & xc <= R.nch(q); else, keep = true(size(xc)); end
                if sum(keep) < max(2, wr / 16), continue, end
                lo = min(xc(keep));  hi = max(xc(keep));
                tt = find(T.rec == q & T.piece == p & T.c0 + 8 <= lo & T.c0 + 291 >= hi);
                tile = NaN;
                if ~isempty(tt), [~, ii] = min(abs(T.c0(tt) + 150 - (lo + hi) / 2)); tile = tt(ii); end
                rows(end+1, :) = {q, j, p, copy, tile, Ar.class(j), Ar.role(j), lo, hi, numel(paths) + 1}; %#ok<AGROW>
                paths{end+1} = [rr(keep), xc(keep)]; %#ok<AGROW>
            end
        end
    end
end
U = cell2table(rows, 'VariableNames', {'rec','curve','piece','copy','tile','class','oldRole','lo','hi','path'});  U.copy = string(U.copy);  U.class = string(U.class);  U.oldRole = string(U.oldRole);
D = struct('R', R, 'T', T, 'blk', {blk}, 'quietEntry', {qe}, 'U', U, 'paths', {paths}, 'S0', R.S0);
save(f, 'D', '-v7.3');
fprintf('tileData: %d tiles, %d units (%d without a tile that contains the path)\n', height(T), height(U), sum(isnan(U.tile)));
end
