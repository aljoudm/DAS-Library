function out = mirrorContamination(root, S0)
%MIRRORCONTAMINATION  How many "quiet" windows of the Brno studies contain the mirror copy S0 - c of a labelled event (CROSS_BASELINE part A, item 4). Labels only.
%   A window (channels ch, rows a..b) is contaminated if some labelled curve of any class overlaps its rows (+-1 s) and its mirror interval
%   [S0 - xmax - 100, S0 - xmin + 100] meets the window channels (the same margin of 100 channels as the original quiet rule).
arguments
    root (1,1) string
    S0 (1,1) double = 1632
end
C = crossSetup(root);  R = C.rec;  M = C.M;  W = C.W;  A = brnoEvents(root, AllFolders=true);
contam = @(Ar, ch, a, b, g) any(Ar.ymax >= a - g & Ar.ymin <= b + g & (S0 - Ar.xmax - 100) <= ch(end) & (S0 - Ar.xmin + 100) >= ch(1));
% old windows
mc = false(height(M), 1);
for i = find(M.kind == "quiet").'
    q = find(R.name == M.recording(i));  Ar = A(A.recording == R.name(q), :);  g = ceil(20000 / R.spr(q));
    ch = W.c0(i):(W.c0(i) + 299);  mc(i) = contam(Ar, ch, W.r0(i), W.r0(i) + R.wr(q) - 1, 10);
end
S = load(fullfile(tempdir, 'detector_v2_cache', 'S.mat')).S;
oldQ = M.kind == "quiet";
fprintf('OLD quiet windows (the 76 of the detector studies): %d of %d contaminated (dev %d of %d, locked %d of %d)\n', sum(mc & oldQ), sum(oldQ), sum(mc & oldQ & M.role == "dev"), sum(oldQ & M.role == "dev"), sum(mc & oldQ & M.role == "locked"), sum(oldQ & M.role == "locked"));
for v = ["v0" "B"]
    s = S(S.variant == v, :);  s = s(oldQ(s.window), :);  c = mc(s.window);
    fprintf('   score %s: contaminated median %.0f (n %d), clean median %.0f (n %d)\n', v, median(s.score(c)), sum(c), median(s.score(~c)), sum(~c));
end
% matched windows
m = C.matched;  mm = false(height(m), 1);
for j = 1:height(m)
    q = m.rec(j);  Ar = A(A.recording == R.name(q), :);  a = (m.piece(j) - 1) * R.wr(q);
    mm(j) = contam(Ar, m.c0(j):(m.c0(j) + 299), a, a + R.wr(q) - 1, ceil(20000 / R.spr(q)));
end
fprintf('MATCHED quiet windows: %d of %d contaminated (dev %d of %d, locked %d of %d)\n', sum(mm), numel(mm), sum(mm & m.role == "dev"), sum(m.role == "dev"), sum(mm & m.role == "locked"), sum(m.role == "locked"));
Sc = load(fullfile(tempdir, 'cross_baseline', 'scores_dev_p2.mat')).Sc;
t = Sc(Sc.detector == "B+Base" & Sc.kind == "matched" & Sc.mode == "all" & Sc.testRec == Sc.rec & Sc.kept, :);
c = mm(t.window);  fprintf('   B+Base score of dev matched windows: contaminated median %.0f (n %d), clean median %.0f (n %d); of the 20 highest: %d contaminated\n', median(t.score(c)), sum(c), median(t.score(~c)), sum(~c), sum(c(topIdx(t.score, 20))));
% baseline pieces: (channel, piece) entries called quiet by the original rule that are in fact mirror-contaminated
tot = 0;  bad = 0;  rowsR = {};
for q = 1:height(R)
    Ar = A(A.recording == R.name(q), :);  Q = C.quiet{q};  g = ceil(20000 / R.spr(q));  nB = 0;
    for p = 1:R.nP(q)
        a = (p - 1) * R.wr(q);  b = a + R.wr(q) - 1;  k = find(Ar.ymax >= a - g & Ar.ymin <= b + g);
        Mb = false(R.nch(q), 1);
        for j = k.', lo = max(1, S0 - Ar.xmax(j) - 100);  hi = min(R.nch(q), S0 - Ar.xmin(j) + 100);  if lo <= hi, Mb(lo:hi) = true; end, end
        nB = nB + sum(Q(:, p) & Mb);  tot = tot + sum(Q(:, p));  bad = bad + sum(Q(:, p) & Mb);
    end
    rowsR(end+1, :) = {R.name(q), sum(Q(:)), nB, nB / sum(Q(:))}; %#ok<AGROW>
end
fprintf('BASELINE pieces: %d of %d (channel, piece) entries called quiet are mirror-contaminated (%.1f %%)\n', bad, tot, 100 * bad / tot);
T = cell2table(rowsR, 'VariableNames', {'recording','quietEntries','contaminated','share'});  T.recording = string(T.recording);  disp(T);
% baselines of the event windows: share of contaminated pieces among those used (mode all)
ev = find(M.kind == "event");  sh = zeros(numel(ev), 1);
for n = 1:numel(ev)
    i = ev(n);  q0 = find(R.name == M.recording(i));  ch = W.c0(i):(W.c0(i) + 299);  u = 0;  b = 0;
    for q = find(R.day == R.day(q0) & (1:height(R)).' ~= q0).'
        Ar = A(A.recording == R.name(q), :);  g = ceil(20000 / R.spr(q));
        for p = 1:R.nP(q)
            a = (p - 1) * R.wr(q);  bb = a + R.wr(q) - 1;  Qp = C.quiet{q}(ch, p);  if ~any(Qp), continue, end
            k = Ar.ymax >= a - g & Ar.ymin <= bb + g;
            mb = any(k & (S0 - Ar.xmax - 100) <= ch(end) & (S0 - Ar.xmin + 100) >= ch(1));
            u = u + sum(Qp);  if mb, b = b + sum(Qp); end
        end
    end
    sh(n) = b / max(u, 1);
end
fprintf('Event-window baselines: median share of contaminated entries %.2f, %d of %d event windows have more than 10 %% contaminated entries\n', median(sh), sum(sh > 0.1), numel(sh));
% noise model: the dev quiet windows of the old set
nmw = oldQ & M.role == "dev";
fprintf('NOISE MODEL windows (dev quiet windows used by noiseFromRecording): %d, contaminated %d (%.0f %%)\n', sum(nmw), sum(nmw & mc), 100 * sum(nmw & mc) / sum(nmw));
out = struct('oldContam', mc, 'matchedContam', mm, 'pieceTable', T, 'eventShare', sh);
save(fullfile(tempdir, 'cross_baseline', 'mirror_contam.mat'), 'out');
tabw = table(M.recording(oldQ), W.c0(oldQ), M.role(oldQ), mc(oldQ), 'VariableNames', {'recording','c0','role','contaminated'});
writetable(tabw, fullfile(fileparts(mfilename('fullpath')), 'results', 'mirror_old_quiet_windows.csv'));
writetable(table(m.recording, m.piece, m.c0, m.role, mm, 'VariableNames', {'recording','piece','c0','role','contaminated'}), fullfile(fileparts(mfilename('fullpath')), 'results', 'mirror_matched_windows.csv'));
writetable(T, fullfile(fileparts(mfilename('fullpath')), 'results', 'mirror_baseline_pieces.csv'));
end

function ix = topIdx(x, k), [~, o] = sort(x, 'descend');  ix = o(1:k); end
