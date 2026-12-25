function T = mirrorExperiment(root)
%MIRROREXPERIMENT  Part A of the next task: does a labelled event appear again at channel S - c (a fibre that goes out and comes back)? Exploratory.
%   For every labelled curve (all recordings, all folders) the series a(t) = envelope at the channel of the curve and b_S(t) = envelope at S - c(t), 0.1 s bins,
%   curve rows +-2 s; Pearson correlation of log band energy. Also the shift hypothesis c + D.
C = crossSetup(root);  R = C.rec;  E = mirrorEnvelopes(root);
A = brnoEvents(root, AllFolders=true);
Sg = 1450:1800;  D = -1600:1600;
rows = {};  RM = [];  RS = [];  rng(1);
for q = 1:height(R)
    Ar = A(A.recording == R.name(q), :);  env = E{q};  nb = size(env, 2);  nch = size(env, 1);
    for j = 1:height(Ar)
        r = (Ar.ymin(j) - 20):(Ar.ymax(j) + 20);  r = r(r >= 0);
        tr = nan(size(r));  k = r >= Ar.ymin(j) & r <= Ar.ymax(j);  tt = double(Ar.traj{j}(:));  tr(k) = tt(r(k) - Ar.ymin(j) + 1);
        tr = fillmissing(tr, 'nearest');  ch = round(tr);
        off = r - (floor(r / R.wr(q))) * R.wr(q);  p = floor(r / R.wr(q)) + 1;
        bin = (p - 1) * 80 + min(80, floor(off * R.spr(q) / 20000 * 10) + 1);
        ok = p <= R.nP(q) & ch >= 1 & ch <= nch;  bin = bin(ok);  ch = ch(ok);
        % one value per bin (mean over rows in the bin)
        [ub, ~, g] = unique(bin);  cb = round(accumarray(g(:), ch(:), [], @mean)).';
        if numel(ub) < 12, continue, end
        a = env(sub2ind(size(env), cb, ub));
        rm = nan(1, numel(Sg));  rs = nan(1, numel(D));
        for s = 1:numel(Sg)
            pc = Sg(s) - cb;  v = pc >= 1 & pc <= nch & abs(pc - cb) > 150;
            if nnz(v) >= 12, rm(s) = corrp(a(v), env(sub2ind(size(env), pc(v), ub(v)))); end
        end
        for d = 1:numel(D)
            pc = cb + D(d);  v = pc >= 1 & pc <= nch & abs(D(d)) > 150;
            if nnz(v) >= 12, rs(d) = corrp(a(v), env(sub2ind(size(env), pc(v), ub(v)))); end
        end
        RM = [RM; rm]; RS = [RS; rs]; %#ok<AGROW>
        rows(end+1, :) = {R.name(q), Ar.class(j), Ar.curve(j), median(cb), numel(ub), q}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'recording','class','curve','channel','bins','rec'});  T.recording = string(T.recording);  T.class = string(T.class);
save(fullfile(tempdir, 'cross_baseline', 'mirror_corr.mat'), 'T', 'RM', 'RS', 'Sg', 'D');
fprintf('%d labelled curves analysed\n', height(T));
end
function r = corrp(x, y)
x = double(x(:)) - mean(x);  y = double(y(:)) - mean(y);
d = sqrt(sum(x.^2) * sum(y.^2));  if d == 0, r = NaN; else, r = sum(x .* y) / d; end
end
