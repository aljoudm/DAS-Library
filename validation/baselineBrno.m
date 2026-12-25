function [Tdev, Tlock, info] = baselineBrno(root, opts)
%BASELINEBRNO  Channel baseline on the Brno windows (rules: BASELINE_RULES.md, section "Real recordings"). Third detector study on the same data.
%   [Tdev, Tlock, info] = baselineBrno(root)     root = folder with extract/ and raw/ (validation/README.md)
%   Windows = those of detectorStudyV2 (cache). The baseline of a window = the latest (up to 3) quiet 8 s pieces of the SAME 300 channels of the SAME
%   recording that end at least 1 s before the window starts (no annotated curve within 100 channels, any class folder). No piece -> window left out of ALL detectors.
%   Detectors: v0, A, B, AB (scores of detectorStudyV2, unchanged) and v0+Base, B+Base. Quantile rule Q only, 5 %.
%   Dev first (leave-one-recording-out); the locked part is run ONCE: set opts.RunLocked=true. Not an independent test (see the rules).
arguments
    root (1,1) string
    opts.CacheDir (1,1) string = fullfile(tempdir, 'detector_v2_cache')
    opts.BaseDir (1,1) string = fullfile(tempdir, 'baseline_brno_cache')
    opts.RunLocked (1,1) logical = false
    opts.ResultsDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
end
if ~isfolder(opts.BaseDir), mkdir(opts.BaseDir); end
M = load(fullfile(opts.CacheDir, 'M.mat')).M;  S = load(fullfile(opts.CacheDir, 'S.mat')).S;
A = brnoEvents(root, AllFolders=true);
W = windowSpecs(A, M);                                         % one row per window of M: recording, channels, rows
nW = height(M);  fsO = 500;  secs = 8;  dec = 40;
kept = false(nW, 1);  pieces = zeros(nW, 1);  baseE = cell(nW, 1);
want = M.role == "dev" | opts.RunLocked;                     % the data of the locked windows are not read, and not scored, until RunLocked=true
for i = 1:nW
    bf = fullfile(opts.BaseDir, sprintf('base_%03d.mat', i));
    R = A(A.recording == W.recording(i), :);
    [rowsP, ok] = quietPieces(R, W.ch(i, :), W.r0(i), W.wr(i));                 % labels only
    np = size(rowsP, 1);  pieces(i) = np;  kept(i) = ok;  base = [];
    if ~want(i), continue, end
    if isfile(bf), b = load(bf);  baseE{i} = b.base; continue, end
    if ok
        q = cell(1, size(rowsP, 1));
        for p = 1:size(rowsP, 1)
            X = brnoSlab(R.h5(1), W.ch(i, :), rowsP(p, 1), rowsP(p, 2), R.spr(1), R.nt(1), dec);
            X = double(X(:, 1:min(size(X, 2), secs * fsO)));
            q{p} = struct('dL', X, 'z', (0:size(X, 1)-1) * M.spacing(i), 'fs', fsO);
        end
        base = dasim.channelBaseline(q);
    end
    save(bf, 'ok', 'np', 'base', '-mat');  baseE{i} = base;
    fprintf('baselineBrno: window %d/%d %s %s kept=%d pieces=%d\n', i, nW, M.recording(i), M.kind(i), ok, pieces(i));
end
% new scores
nmv = ["v0+Base" "B+Base"];
rows = {};
for i = find(kept & want).'
    Xw = load(M.file(i)).X;  out = struct('dL', double(Xw), 'z', (0:size(Xw, 1)-1) * M.spacing(i), 'fs', fsO);
    bs = baseE{i};
    h1 = dasim.detect(out, Baseline=bs);  h2 = dasim.detect(out, BlockSeconds=0.5, Pool="max", Baseline=bs);
    for v = 1:2
        h = {h1, h2};  h = h{v};  dP = min(abs(M.pathZ{i} - h.position));  if isempty(dP), dP = NaN; end
        rows(end+1, :) = {i, nmv(v), h.score, h.position, dP, abs(M.ownMid(i) - h.position)}; %#ok<AGROW>
    end
end
Snew = cell2table(rows, 'VariableNames', {'window','variant','score','position','distPath','distMid'});  Snew.variant = string(Snew.variant);
use = kept & want;
Sold = S(ismember(S.window, find(use)) & ismember(S.variant, ["v0" "A" "B" "AB"]), :);
S6 = [Sold; Snew];
newIdx = zeros(nW, 1);  newIdx(use) = 1:nnz(use);
M2 = M(use, :);  S6.window = newIdx(S6.window);
[Td, Qd] = detectorV2Report(M2, S6, "dev");
Td = Td(Td.rule == "Q", :);  Qd = Qd(Qd.rule == "Q", :);
writetable(Td, fullfile(opts.ResultsDir, 'baseline_brno_dev_by_class.csv'));  writetable(Qd, fullfile(opts.ResultsDir, 'baseline_brno_dev_false_alarms.csv'));
Tdev = struct('T', Td, 'Q', Qd);  Tlock = [];
lo = table(M.kind, M.class, M.role, kept, pieces, 'VariableNames', {'kind','class','role','kept','pieces'});
info.leftOut = groupsummary(lo, {'role','kind','class'}, 'sum', 'kept');  info.leftOut.total = info.leftOut.GroupCount;  info.leftOut.left = info.leftOut.GroupCount - info.leftOut.sum_kept;
writetable(info.leftOut(:, {'role','kind','class','total','left'}), fullfile(opts.ResultsDir, 'baseline_brno_left_out.csv'));
info.kept = kept;  info.pieces = pieces;
if opts.RunLocked
    [Tl, Ql] = detectorV2Report(M2, S6, "locked");
    Tl = Tl(Tl.rule == "Q", :);  Ql = Ql(Ql.rule == "Q", :);
    writetable(Tl, fullfile(opts.ResultsDir, 'baseline_brno_locked_by_class.csv'));  writetable(Ql, fullfile(opts.ResultsDir, 'baseline_brno_locked_false_alarms.csv'));
    Tlock = struct('T', Tl, 'Q', Ql);
end
end

function W = windowSpecs(A, M)
% the layout of detectorStudyV2.buildWindows without reading any data; checked against M
evCls = ["walking" "running" "vehicle" "fence" "construction"];
NC = 300;  secs = 8;
rows = {};
recs = unique(A.recording, 'stable');
for q = 1:numel(recs)
    R = A(A.recording == recs(q), :);
    spr = R.spr(1);  nt = R.nt(1);  nch = R.nch(1);  nrow = floor(nt / spr);  wr = ceil(secs * 20000 / spr);
    if ismember(R.class(1), evCls)
        for i = 1:height(R)
            rmid = round((R.ymin(i) + R.ymax(i)) / 2);
            r0 = min(max(0, rmid - floor(wr/2)), nrow - wr);
            tr = double(R.traj{i}(:));  cm = round(tr(min(numel(tr), max(1, rmid - R.ymin(i) + 1))));
            c0 = min(max(1, cm - NC/2), nch - NC + 1);
            rows(end+1, :) = {string(R.recording(1)), "event", string(R.class(1)), R.curve(i), c0:(c0 + NC - 1), r0, wr}; %#ok<AGROW>
        end
    end
    for f = [0.1 0.3 0.5 0.7 0.9]
        rc = round(f * nrow);  r0 = min(max(0, rc - floor(wr/2)), nrow - wr);  r1 = r0 + wr - 1;
        busy = R.ymax >= r0 - 10 & R.ymin <= r1 + 10;
        for cc = [150 450 750 1050 1350]
            c0 = min(max(1, cc - NC/2), nch - NC + 1);  ch = c0:(c0 + NC - 1);
            if ~any(busy & R.xmax >= ch(1) - 100 & R.xmin <= ch(end) + 100)
                rows(end+1, :) = {string(R.recording(1)), "quiet", string(R.class(1)), -1, ch, r0, wr}; %#ok<AGROW>
                break
            end
        end
    end
end
W = cell2table(rows, 'VariableNames', {'recording','kind','class','curve','ch','r0','wr'});
if height(W) ~= height(M) || any(W.recording ~= M.recording) || any(W.kind ~= M.kind) || any(W.class ~= M.class)
    error('baselineBrno:layout', 'The window layout does not match the cached windows of detectorStudyV2.');
end
end

function [rowsP, ok] = quietPieces(R, ch, r0, wr)
% latest up to 3 non-overlapping pieces of wr rows that end at least 1 s (rows) before r0, with no annotated curve within 100 channels of ch
spr = R.spr(1);  guard = ceil(1 * 20000 / spr);
rEnd = r0 - guard - 1;
rowsP = zeros(0, 2);
if rEnd < wr - 1, ok = false; return, end
nrow = max(R.ymax) + 1;
busy = false(1, max(nrow, rEnd + 1));
sel = R.xmax >= ch(1) - 100 & R.xmin <= ch(end) + 100;
for j = find(sel).', busy(R.ymin(j) + 1:min(R.ymax(j) + 1, numel(busy))) = true; end
r = rEnd;
while r >= wr - 1 && size(rowsP, 1) < 3
    seg = (r - wr + 1):r;
    if ~any(busy(seg + 1))
        rowsP(end+1, :) = [seg(1) seg(end)]; %#ok<AGROW>
        r = r - wr;
    else
        r = r - 1;
    end
end
ok = ~isempty(rowsP);
end
