function H = hiddenActivity(root, S0)
%HIDDENACTIVITY  Test for real vibration in a window of a looped cable: real vibration is seen at channel c and at its mirror channel S0 - c at the same time, instrument noise is not.
%   Per channel pair (c, S0 - c +- 1): Pearson correlation of the log band energy in 0.1 s bins (best of the three partner offsets). A channel is "active" if r >= r0 and at least
%   30 % of the channels within +-25 of it are above r0 too (persistence); r0 = 99th percentile of the best-of-three correlation after circular time shifts of >= 2 s
%   (null, all pairs of all pieces). A window or piece is flagged "hidden activity" if more than 5 % of its channels are active. Definition frozen in CROSS_BASELINE_RULES2.md.
arguments
    root (1,1) string
    S0 (1,1) double = 1632
end
C = crossSetup(root);  R = C.rec;  E = mirrorEnvelopes2(root);
rng(7);  nB = 80;
% per piece: r(c) for c = 1 .. S0 - 1 - 1 (pairs with partner inside the fibre), real and shifted
r0 = [];  Rr = cell(height(R), 1);  Rn = Rr;
nullAll = [];
for q = 1:height(R)
    nch = R.nch(q);  cs = (1:min(nch, S0 - 2)).';  cs = cs(S0 - cs >= 2 & S0 - cs + 1 <= nch);
    Rr{q} = nan(numel(cs), R.nP(q));  Rn{q} = Rr{q};
    for p = 1:R.nP(q)
        b = (p-1)*nB + (1:nB);  A = double(E{q}(cs, b));  A = A - mean(A, 2);  na = sqrt(sum(A.^2, 2));
        best = -inf(numel(cs), 1);  bestN = best;  wrongS = S0 + sign(randn) * (40 + randi(160));
        for d = -1:1
            Bm = double(E{q}(S0 - cs + d, b));  Bm = Bm - mean(Bm, 2);  nb = sqrt(sum(Bm.^2, 2));
            best = max(best, sum(A .* Bm, 2) ./ (na .* nb + eps));
        end
        % null: same time bins, but a partner at a WRONG mirror sum (S0 +-40..200): keeps common-mode fluctuations that hit all channels at once
        for d = -1:1
            pc = min(max(wrongS - cs + d, 1), nch);
            Bm = double(E{q}(pc, b));  Bm = Bm - mean(Bm, 2);  nb = sqrt(sum(Bm.^2, 2));
            bestN = max(bestN, sum(A .* Bm, 2) ./ (na .* nb + eps));
        end
        Rr{q}(:, p) = best;  Rn{q}(:, p) = bestN;  nullAll = [nullAll; bestN]; %#ok<AGROW>
    end
end
r0 = quantile(nullAll(isfinite(nullAll)), 0.99);
fprintf('r0 (99th percentile of the shifted-time correlation) = %.3f\n', r0);
act = @(r) activeMask(r, r0);
% per piece and recording: share of active channels (real and null) per channel block of 300
rows = {};  AK = cell(height(R), 1);  AN = AK;
for q = 1:height(R)
    AK{q} = false(size(Rr{q}));  AN{q} = AK{q};
    for p = 1:R.nP(q), AK{q}(:, p) = act(Rr{q}(:, p));  AN{q}(:, p) = act(Rn{q}(:, p)); end
    rows(end+1, :) = {R.name(q), mean(AK{q}(:)), mean(AN{q}(:)), mean(mean(AK{q}, 1) > 0.05), mean(mean(AN{q}, 1) > 0.05)}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'recording','activeShare','activeShareNull','piecesFlaggedShare','piecesFlaggedNull'});  T.recording = string(T.recording);
disp(T);
% masks per (channel, piece): a channel and its partner are both marked
hidMask = cell(height(R), 1);  hidNull = hidMask;
for q = 1:height(R)
    nch = R.nch(q);  cs = (1:min(nch, S0 - 2)).';  cs = cs(S0 - cs >= 2 & S0 - cs + 1 <= nch);
    m = false(nch, R.nP(q));  n = m;
    m(cs, :) = AK{q};  n(cs, :) = AN{q};
    for d = -1:1, m(S0 - cs + d, :) = m(S0 - cs + d, :) | AK{q};  n(S0 - cs + d, :) = n(S0 - cs + d, :) | AN{q}; end
    hidMask{q} = m;  hidNull{q} = n;
end
% validation on the labels: share of curves whose own channels (rows of the piece) are active in more than 5 % of the channels
A = brnoEvents(root, AllFolders=true);  vr = [];
for q = 1:height(R)
    Ar = A(A.recording == R.name(q), :);
    for j = 1:height(Ar)
        for p = 1:R.nP(q)
            a = (p - 1) * R.wr(q);  b = a + R.wr(q) - 1;
            if Ar.ymax(j) < a || Ar.ymin(j) > b, continue, end
            ch = max(1, Ar.xmin(j)):min(R.nch(q), Ar.xmax(j));
            ch = ch(ch <= S0 - 2);  if numel(ch) < 5, continue, end
            vr(end+1, :) = [q, j, p, mean(hidMask{q}(ch, p)), mean(hidNull{q}(ch, p))]; %#ok<AGROW>
        end
    end
end
fprintf('labelled curve x piece cases: %d; share of the curve channels active: real %.2f, shifted-time null %.3f; cases with >5 %% active: real %.2f, null %.2f\n', size(vr, 1), mean(vr(:, 4)), mean(vr(:, 5)), mean(vr(:, 4) > 0.05), mean(vr(:, 5) > 0.05));
H = struct('r0', r0, 'S0', S0, 'validation', vr);
save(fullfile(tempdir, 'cross_baseline2', 'hidden_masks.mat'), 'hidMask', 'hidNull', 'H', 'T', '-v7.3');
writetable(T, fullfile(fileparts(mfilename('fullpath')), 'results', 'hidden_activity_pieces.csv'));
end
function a = activeMask(r, r0)
a = r >= r0;  k = movmean(double(a), 51);  a = a & (k >= 0.3);
end
