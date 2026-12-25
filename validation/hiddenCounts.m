function out = hiddenCounts(root)
%HIDDENCOUNTS  How many "quiet" windows of the earlier Brno studies contain hidden activity (correlated with the mirror channel, test of hiddenActivity.m). CROSS_BASELINE_RULES2.md section 3.
%   A window is flagged if more than 5 % of its 300 channels are active in any 8 s piece that overlaps its rows by >= 2 s. Same count with the shifted (wrong-S) null masks as reference.
C = crossSetup(root);  R = C.rec;  M = C.M;  W = C.W;  H = load(fullfile(tempdir, 'cross_baseline2', 'hidden_masks.mat'));
fl = @(q, ch, a, b, mk) flagged(R(q,:), H.(mk){q}, ch, a, b);
oldQ = find(M.kind == "quiet");  f = false(height(M), 2);
for i = oldQ.'
    q = find(R.name == M.recording(i));  ch = W.c0(i):(W.c0(i) + 299);  a = W.r0(i);  b = a + R.wr(q) - 1;
    f(i, :) = [fl(q, ch, a, b, 'hidMask'), fl(q, ch, a, b, 'hidNull')];
end
dev = M.role == "dev";  isq = M.kind == "quiet";
pr = @(nm, k, n) fprintf('%-34s %3d of %3d (%.0f %%)\n', nm, k, n, 100 * k / n);
fprintf('Hidden activity (more than 5 %% of the channels correlated with their mirror channel); in brackets the reference with a wrong mirror sum\n');
pr('old quiet windows (76)', sum(f(isq, 1)), sum(isq));  pr('   reference (null)', sum(f(isq, 2)), sum(isq));
pr('   of them dev', sum(f(isq & dev, 1)), sum(isq & dev));  pr('   of them locked', sum(f(isq & ~dev, 1)), sum(isq & ~dev));
pr('NOISE MODEL windows (61 dev quiet)', sum(f(isq & dev, 1)), sum(isq & dev));
m = C.matched;  fm = false(height(m), 2);
for j = 1:height(m)
    q = m.rec(j);  a = (m.piece(j) - 1) * R.wr(q);  ch = m.c0(j):(m.c0(j) + 299);
    fm(j, :) = [fl(q, ch, a, a + R.wr(q) - 1, 'hidMask'), fl(q, ch, a, a + R.wr(q) - 1, 'hidNull')];
end
pr('matched quiet windows (221)', sum(fm(:, 1)), height(m));  pr('   reference (null)', sum(fm(:, 2)), height(m));
% baseline entries
tot = 0;  bad = 0;  badN = 0;  rows = {};
for q = 1:height(R)
    Q = C.quiet{q};  hm = H.hidMask{q};  hn = H.hidNull{q};
    k = sum(Q(:) & hm(:));  tot = tot + sum(Q(:));  bad = bad + k;  badN = badN + sum(Q(:) & hn(:));
    rows(end+1, :) = {R.name(q), sum(Q(:)), k, k / max(1, sum(Q(:)))}; %#ok<AGROW>
end
pr('baseline entries (channel, piece)', bad, tot);  pr('   reference (null)', badN, tot);
T = cell2table(rows, 'VariableNames', {'recording','quietEntries','hidden','share'});  T.recording = string(T.recording);  disp(T);
out = struct('old', f, 'matched', fm, 'pieceTable', T);
writetable(table(M.recording(isq), W.c0(isq), M.role(isq), f(isq, 1), f(isq, 2), 'VariableNames', {'recording','c0','role','hidden','hiddenNull'}), fullfile(fileparts(mfilename('fullpath')), 'results', 'hidden_old_quiet_windows.csv'));
writetable(table(m.recording, m.piece, m.c0, m.role, fm(:, 1), fm(:, 2), 'VariableNames', {'recording','piece','c0','role','hidden','hiddenNull'}), fullfile(fileparts(mfilename('fullpath')), 'results', 'hidden_matched_windows.csv'));
writetable(T, fullfile(fileparts(mfilename('fullpath')), 'results', 'hidden_baseline_pieces.csv'));
end

function t = flagged(R, mask, ch, a, b, ~)
wr = R.wr(1);
p = unique(max(1, min(size(mask, 2), floor(a / wr) + 1)):max(1, min(size(mask, 2), floor(b / wr) + 1)));
act = false(numel(ch), 1);
for pp = p
    ov = min(b, pp * wr - 1) - max(a, (pp - 1) * wr) + 1;
    if ov >= 0.25 * wr, act = act | mask(ch, pp); end
end
t = mean(act) > 0.05;
end
