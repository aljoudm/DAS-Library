function [M, S] = detectorStudyV2(root, cacheDir)
%DETECTORSTUDYV2  The detector options of DETECTOR_V2_RULES.md on the same windows as detectorStudy (same layout, rules written before).
%   [M, S] = detectorStudyV2(root, cacheDir)
%   M: one row per window (kind, class, recording, role, curve, file, pathZ: labelled path points of the window [m], ownMid [m]).
%   S: one row per window and variant: score, position, distPath, distMid.   The windows are read once and cached (single precision) in cacheDir.
%   Roles: recordings as in brnoEvents; for the running recording the even curves are dev and the odd curves are locked.
arguments
    root (1,1) string
    cacheDir (1,1) string = fullfile(tempdir, 'detector_v2_cache')
end
if ~isfolder(cacheDir), mkdir(cacheDir); end
mf = fullfile(cacheDir, 'M.mat');
if isfile(mf), M = load(mf).M; else, M = buildWindows(root, cacheDir); save(mf, 'M'); end
V = variants();
sf = fullfile(cacheDir, 'S.mat');
if isfile(sf), S = load(sf).S; return, end
rows = {};
for i = 1:height(M)
    X = load(M.file(i)).X;  out = struct('dL', double(X), 'z', (0:size(X, 1)-1) * M.spacing(i), 'fs', 500);
    for v = 1:numel(V.name)
        hit = dasim.detect(out, V.args{v}{:});
        dP = min(abs(M.pathZ{i} - hit.position));  if isempty(dP), dP = NaN; end
        dM = abs(M.ownMid(i) - hit.position);
        rows(end+1, :) = {i, V.name(v), hit.score, hit.position, dP, dM}; %#ok<AGROW>
    end
end
S = cell2table(rows, 'VariableNames', {'window','variant','score','position','distPath','distMid'});
S.variant = string(S.variant);
save(sf, 'S');
end

function V = variants()
V.name = ["v0" "A" "B" "AB"];
V.args = {{}, {'BlockSeconds', 0.5, 'Pool', "mean", 'Normalize', true}, {'BlockSeconds', 0.5, 'Pool', "max"}, {'BlockSeconds', 0.5, 'Pool', "max", 'Normalize', true}};
end

function M = buildWindows(root, cacheDir)
A = brnoEvents(root, AllFolders=true);
evCls = ["walking" "running" "vehicle" "fence" "construction"];
NC = 300;  secs = 8;  dec = 40;  fsO = 500;
rows = {};  n = 0;
recs = unique(A.recording, 'stable');
for q = 1:numel(recs)
    R = A(A.recording == recs(q), :);
    spr = R.spr(1);  nt = R.nt(1);  nch = R.nch(1);  sp = R.spacing(1);  nrow = floor(nt / spr);
    wr = ceil(secs * 20000 / spr);
    if ismember(R.class(1), evCls)
        for i = 1:height(R)
            rmid = round((R.ymin(i) + R.ymax(i)) / 2);
            r0 = min(max(0, rmid - floor(wr/2)), nrow - wr);  r1 = r0 + wr - 1;
            tr = double(R.traj{i}(:));  cm = round(tr(min(numel(tr), max(1, rmid - R.ymin(i) + 1))));
            c0 = min(max(1, cm - NC/2), nch - NC + 1);  ch = c0:(c0 + NC - 1);
            role = R.role(1);
            if R.class(1) == "running", role = "dev"; if mod(R.curve(i), 2) == 1, role = "locked"; end, end
            n = n + 1;  rows(end+1, :) = oneWindow(R, i, 'event', ch, r0, r1, rmid, role, n, cacheDir, dec, secs, fsO); %#ok<AGROW>
        end
    end
    for f = [0.1 0.3 0.5 0.7 0.9]
        rc = round(f * nrow);  r0 = min(max(0, rc - floor(wr/2)), nrow - wr);  r1 = r0 + wr - 1;
        busy = R.ymax >= r0 - 10 & R.ymin <= r1 + 10;
        for cc = [150 450 750 1050 1350]
            c0 = min(max(1, cc - NC/2), nch - NC + 1);  ch = c0:(c0 + NC - 1);
            if ~any(busy & R.xmax >= ch(1) - 100 & R.xmin <= ch(end) + 100)
                n = n + 1;  rows(end+1, :) = oneWindow(R, 0, 'quiet', ch, r0, r1, round((r0+r1)/2), R.role(1), n, cacheDir, dec, secs, fsO); %#ok<AGROW>
                break
            end
        end
    end
    fprintf('detectorStudyV2: %s read (%d windows)\n', recs(q), n);
end
M = cell2table(rows, 'VariableNames', {'kind','class','recording','role','curve','file','pathZ','ownMid','spacing'});
for v = ["kind" "class" "recording" "role" "file"], M.(v) = string(M.(v)); end
end

function r = oneWindow(R, i, kind, ch, r0, r1, rmid, role, n, cacheDir, dec, secs, fsO)
sp = R.spacing(1);
X = brnoSlab(R.h5(1), ch, r0, r1, R.spr(1), R.nt(1), dec);
X = single(X(:, 1:min(size(X, 2), secs * fsO)));
f = fullfile(cacheDir, sprintf('win_%03d.mat', n));  save(f, 'X');
pz = [];
for j = 1:height(R)
    rr = max(R.ymin(j), r0):min(R.ymax(j), r1);
    if isempty(rr), continue, end
    tr = double(R.traj{j}(:));  pz = [pz; (tr(rr - R.ymin(j) + 1) - ch(1)) * sp]; %#ok<AGROW>
end
om = NaN;  cu = -1;
if i > 0
    tr = double(R.traj{i}(:));  k = min(numel(tr), max(1, rmid - R.ymin(i) + 1));  om = (tr(k) - ch(1)) * sp;  cu = R.curve(i);
end
r = {string(kind), string(R.class(1)), string(R.recording(1)), string(role), cu, string(f), pz, om, sp};
end
