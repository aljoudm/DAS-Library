function mirrorShuffle(root, S0)
%MIRRORSHUFFLE  Null test of the mirror hypothesis: mean correlation of a(t) with b(t) = envelope at S0 - c, against the same with the time bins of b permuted.
C = crossSetup(root);  R = C.rec;  E = mirrorEnvelopes(root);  A = brnoEvents(root, AllFolders=true);
rng(2);  nSh = 500;  rt = [];  rsh = [];  recs = [];
for q = 1:height(R)
    Ar = A(A.recording == R.name(q), :);  env = E{q};  nch = size(env, 1);
    for j = 1:height(Ar)
        r = (Ar.ymin(j) - 20):(Ar.ymax(j) + 20);  r = r(r >= 0);
        tr = nan(size(r));  k = r >= Ar.ymin(j) & r <= Ar.ymax(j);  tt = double(Ar.traj{j}(:));  tr(k) = tt(r(k) - Ar.ymin(j) + 1);
        ch = round(fillmissing(tr, 'nearest'));  p = floor(r / R.wr(q)) + 1;  off = r - (p - 1) * R.wr(q);
        bin = (p - 1) * 80 + min(80, floor(off * R.spr(q) / 20000 * 10) + 1);
        ok = p <= R.nP(q) & ch >= 1 & ch <= nch;  bin = bin(ok);  ch = ch(ok);
        [ub, ~, g] = unique(bin);  cb = round(accumarray(g(:), ch(:), [], @mean)).';
        pc = S0 - cb;  v = pc >= 1 & pc <= nch & abs(pc - cb) > 150;
        if nnz(v) < 12, continue, end
        a = double(env(sub2ind(size(env), cb(v), ub(v))));  b = double(env(sub2ind(size(env), pc(v), ub(v))));
        rt(end+1) = cc(a, b);  recs(end+1) = q; %#ok<AGROW>
        s = zeros(1, nSh);  for i = 1:nSh, s(i) = cc(a, b(randperm(numel(b)))); end
        rsh(end+1, :) = s; %#ok<AGROW>
    end
end
m = mean(rt, 'omitnan');  ms = mean(rsh, 1, 'omitnan');
fprintf('S0 = %d: %d events, mean r = %.3f; shuffled-time mean r: mean %.3f, sd %.3f, max over %d shuffles %.3f -> true value is %.1f sd above\n', S0, numel(rt), m, mean(ms), std(ms), nSh, max(ms), (m - mean(ms)) / std(ms));
fprintf('events with r > 0.3: %d of %d; r > 0.5: %d\n', sum(rt > 0.3), numel(rt), sum(rt > 0.5));
for d = unique(extractBetween(R.name(recs), "_20", "T"))'
end
days = extractBetween(R.name(recs), "_", "T");  days = string(days(:)).';
for d = unique(days), fprintf('  day %s: %d events, mean r %.3f\n', d, sum(days == d), mean(rt(days == d))); end
end
function r = cc(x, y), x = x(:) - mean(x);  y = y(:) - mean(y);  r = sum(x .* y) / sqrt(sum(x.^2) * sum(y.^2)); end
