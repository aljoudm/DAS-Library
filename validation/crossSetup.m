function C = crossSetup(root, opts)
%CROSSSETUP  Layout of the cross-recording baseline study from the labels only (CROSS_BASELINE_RULES.md, sections 0-3). No signal data are read.
%   C.rec     one row per recording: name, day, stamp (day + time of the name; order inside a day), role, nch, spr, wr, nP (pieces), spacing, h5
%   C.quiet   cell per recording: logical [nch x nP], channel c quiet in piece p (no label of any class within 100 channels, +-1 s)
%   C.M       the windows of detectorStudyV2 (event and old quiet windows), C.W their channels / rows (checked against M)
%   C.matched the matched quiet windows: rec (index), piece, c0, role, recording
arguments
    root (1,1) string
    opts.CacheDir (1,1) string = fullfile(tempdir, 'detector_v2_cache')
end
A = brnoEvents(root, AllFolders=true);
M = load(fullfile(opts.CacheDir, 'M.mat')).M;
recs = unique(A.recording, 'stable');
nR = numel(recs);
name = recs;  day = strings(nR, 1);  stamp = strings(nR, 1);  role = strings(nR, 1);
nch = zeros(nR, 1);  spr = nch;  wr = nch;  nP = nch;  sp = nch;  h5 = strings(nR, 1);
quiet = cell(nR, 1);
for q = 1:nR
    R = A(A.recording == recs(q), :);
    tok = regexp(recs(q), '(\d{4}-\d{2}-\d{2})T(\d{6})', 'tokens', 'once');
    day(q) = tok(1);  stamp(q) = tok(1) + "T" + tok(2);
    role(q) = R.role(1);  nch(q) = R.nch(1);  spr(q) = R.spr(1);  sp(q) = R.spacing(1);  h5(q) = R.h5(1);
    nrow = floor(R.nt(1) / spr(q));  wr(q) = ceil(8 * 20000 / spr(q));  nP(q) = floor(nrow / wr(q));
    guard = ceil(20000 / spr(q));
    Q = true(nch(q), nP(q));
    for p = 1:nP(q)
        a = (p - 1) * wr(q);  b = a + wr(q) - 1;
        busy = find(R.ymax >= a - guard & R.ymin <= b + guard);
        for j = busy.'
            Q(max(1, R.xmin(j) - 100):min(nch(q), R.xmax(j) + 100), p) = false;
        end
    end
    quiet{q} = Q;
end
C.rec = table(name, day, stamp, role, nch, spr, wr, nP, sp, h5, 'VariableNames', {'name','day','stamp','role','nch','spr','wr','nP','spacing','h5'});
C.quiet = quiet;
C.M = M;
C.W = windowSpecs(A, M);
% matched quiet windows
c0s = [1 301 1001 1301];  rows = {};
for q = 1:nR
    R = A(A.recording == recs(q), :);
    for p = 1:nP(q)
        a = (p - 1) * wr(q);  b = a + wr(q) - 1;  guard = ceil(20000 / spr(q));
        busy = R.ymax >= a - guard & R.ymin <= b + guard;
        for c0 = c0s
            if c0 + 299 > nch(q), continue, end
            if ~any(busy & R.xmax >= c0 - 100 & R.xmin <= c0 + 399)
                rows(end+1, :) = {q, p, c0, role(q), recs(q)}; %#ok<AGROW>
            end
        end
    end
end
C.matched = cell2table(rows, 'VariableNames', {'rec','piece','c0','role','recording'});
C.matched.role = string(C.matched.role);  C.matched.recording = string(C.matched.recording);
end

function W = windowSpecs(A, M)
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
            rows(end+1, :) = {string(R.recording(1)), "event", string(R.class(1)), R.curve(i), c0, r0, wr, i}; %#ok<AGROW>
        end
    end
    for f = [0.1 0.3 0.5 0.7 0.9]
        rc = round(f * nrow);  r0 = min(max(0, rc - floor(wr/2)), nrow - wr);  r1 = r0 + wr - 1;
        busy = R.ymax >= r0 - 10 & R.ymin <= r1 + 10;
        for cc = [150 450 750 1050 1350]
            c0 = min(max(1, cc - NC/2), nch - NC + 1);  ch = c0:(c0 + NC - 1);
            if ~any(busy & R.xmax >= ch(1) - 100 & R.xmin <= ch(end) + 100)
                rows(end+1, :) = {string(R.recording(1)), "quiet", string(R.class(1)), -1, c0, r0, wr, 0}; %#ok<AGROW>
                break
            end
        end
    end
end
W = cell2table(rows, 'VariableNames', {'recording','kind','class','curve','c0','r0','wr','labelRow'});
if height(W) ~= height(M) || any(W.recording ~= M.recording) || any(W.kind ~= M.kind) || any(W.class ~= M.class)
    error('crossSetup:layout', 'The window layout does not match the cached windows of detectorStudyV2.');
end
end
