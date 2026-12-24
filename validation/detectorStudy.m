function W = detectorStudy(root, cacheFile)
%DETECTORSTUDY  dasim.detect, unchanged, on windows of the real Brno recordings. Rules: DETECTOR_RULES.md (written before the run).
%   W = detectorStudy(root, cacheFile)   table, one row per window: kind (event/quiet), class, recording, role, curve, score, position, distances.
%   The thresholds and the counts are made by detectorReport. Nothing is tuned.
arguments
    root (1,1) string
    cacheFile (1,1) string = fullfile(tempdir, 'detector_windows.mat')
end
if isfile(cacheFile), W = load(cacheFile).W; return, end
A = brnoEvents(root, AllFolders=true);
evCls = ["walking" "running" "vehicle" "fence" "construction"];
NC = 300;  secs = 8;  dec = 40;  fsO = 500;
rows = {};
recs = unique(A.recording, 'stable');
for q = 1:numel(recs)
    R = A(A.recording == recs(q), :);
    spr = R.spr(1);  nt = R.nt(1);  nch = R.nch(1);  sp = R.spacing(1);  nrow = floor(nt / spr);
    wr = ceil(secs * 20000 / spr);                                   % rows per window
    % ---- event windows
    if ismember(R.class(1), evCls)
        for i = 1:height(R)
            rmid = round((R.ymin(i) + R.ymax(i)) / 2);
            r0 = min(max(0, rmid - floor(wr/2)), nrow - wr);  r1 = r0 + wr - 1;
            tr = double(R.traj{i}(:));  cm = round(tr(min(numel(tr), max(1, rmid - R.ymin(i) + 1))));
            c0 = min(max(1, cm - NC/2), nch - NC + 1);  ch = c0:(c0 + NC - 1);
            rows(end+1, :) = scoreWindow(R, i, 'event', R.class(1), ch, r0, r1, wr, dec, fsO, secs, rmid); %#ok<AGROW>
        end
    end
    % ---- quiet windows
    for f = [0.1 0.3 0.5 0.7 0.9]
        rc = round(f * nrow);  r0 = min(max(0, rc - floor(wr/2)), nrow - wr);  r1 = r0 + wr - 1;
        busy = R.ymax >= r0 - 10 & R.ymin <= r1 + 10;                % labelled curves active in the window +- 1 s (10 rows)
        for cc = [150 450 750 1050 1350]
            c0 = min(max(1, cc - NC/2), nch - NC + 1);  ch = c0:(c0 + NC - 1);
            if ~any(busy & R.xmax >= ch(1) - 100 & R.xmin <= ch(end) + 100)
                rows(end+1, :) = scoreWindow(R, 0, 'quiet', R.class(1), ch, r0, r1, wr, dec, fsO, secs, round((r0+r1)/2)); %#ok<AGROW>
                break
            end
        end
    end
    fprintf('detectorStudy: %s done (%d windows so far)\n', recs(q), size(rows, 1));
end
W = cell2table(rows, 'VariableNames', {'kind','class','recording','role','curve','score','position','distPath','distMid','channel0','row0'});
for v = ["kind" "class" "recording" "role"], W.(v) = string(W.(v)); end
save(cacheFile, 'W');
end

function r = scoreWindow(R, i, kind, cls, ch, r0, r1, wr, dec, fsO, secs, rmid)
sp = R.spacing(1);
[X, ~] = brnoSlab(R.h5(1), ch, r0, r1, R.spr(1), R.nt(1), dec);
X = X(:, 1:min(size(X, 2), secs * fsO));
out = struct('dL', X, 'z', (0:numel(ch)-1) * sp, 'fs', fsO);
hit = dasim.detect(out);                                          % as it is: Band [8 200], EdgeChannels 8, Smooth 5
dP = NaN;  dM = NaN;
% labelled path points of the window: every curve of the recording with rows inside it
best = Inf;
for j = 1:height(R)
    rr = max(R.ymin(j), r0):min(R.ymax(j), r1);
    if isempty(rr), continue, end
    tr = double(R.traj{j}(:));  z = (tr(rr - R.ymin(j) + 1) - ch(1)) * sp;
    best = min(best, min(abs(z - hit.position)));
end
if ~isinf(best), dP = best; end
if i > 0
    tr = double(R.traj{i}(:));  k = min(numel(tr), max(1, rmid - R.ymin(i) + 1));
    dM = abs((tr(k) - ch(1)) * sp - hit.position);
end
r = {string(kind), string(cls), string(R.recording(1)), string(R.role(1)), double(max(i-1, -1)), hit.score, hit.position, dP, dM, ch(1), r0};
if i > 0, r{5} = R.curve(i); end
end
