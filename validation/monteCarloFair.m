function T = monteCarloFair(workDir, resultsDir)
%MONTECARLOFAIR  Fair comparison of the two detectors from the SAVED Monte Carlo scores (rules: MONTE_CARLO_RULES.md, Addendum 1).
%   No event run is simulated again and no detector is changed. Both detectors get the same threshold rule at 5 % false alarms:
%   SET half of the background runs -> threshold; CHECK half -> false-alarm rate; then all event runs are re-scored.
arguments
    workDir (1,1) string = fullfile(tempdir, 'monte_carlo')
    resultsDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
end
limit = [20 15 30];  q = 0.05;
RUN = table();  rowsFA = {};  thr = cell(3, 3, 2);
for d = 1:3
    for g = 1:3
        B = load(fullfile(workDir, sprintf('block_d%d_g%d.mat', d, g)));  RUN = [RUN; B.mine]; %#ok<AGROW>
        distGrid = B.distGrid;  nb = numel(distGrid);
        for s = 1:2
            all_ = cat(2, B.bgCal(:, :, s), B.bgTest(:, :, s));          % 100 runs per distance
            setH = all_(:, 1:2:end);  chk = all_(:, 2:2:end);             % odd / even runs
            t = zeros(1, nb);  fa = 0;  n = 0;
            for j = 1:nb
                x = sort(setH(j, :));  k = ceil((numel(x) + 1) * (1 - q));  t(j) = x(min(k, numel(x)));
                fa = fa + sum(chk(j, :) > t(j));  n = n + size(chk, 2);
            end
            ci = dasim.internal.wilson(fa, n);
            rowsFA(end+1, :) = {d, g, s, fa, n, fa/n, ci(1), ci(2)}; %#ok<AGROW>
            thr{d, g, s} = t;
        end
    end
end
FA = cell2table(rowsFA, 'VariableNames', {'device','group','detector','falseAlarms','checkRuns','rate','lo','hi'});
writetable(FA, fullfile(resultsDir, 'monte_carlo_fair_falsealarms.csv'));
RUN = sortrows(RUN, 'run');
old = readtable(fullfile(resultsDir, 'monte_carlo_runs.csv'));
n = height(RUN);  Lq = cell(1, 2);
for s = 1:2
    sc = RUN.scoreDefault;  dist = RUN.distDefault;  if s == 2, sc = RUN.scoreB;  dist = RUN.distB; end
    th = nan(n, 1);
    for d = 1:3, for g = 1:3
        m = RUN.device == d & RUN.group == g;
        th(m) = exp(interp1(distGrid, log(thr{d, g, s}), RUN.distance(m)));
    end, end
    Lq{s} = struct('det', sc > th, 'cor', sc > th & dist <= limit(RUN.device).');
end
sEdges = logspace(log10(0.02), log10(3), 6);  sBin = discretize(RUN.strength, sEdges);  dBin = discretize(RUN.distance, [0:5:25 30.0001]);
% old correct flags (from the saved long table)
oldC = cell(1, 2);  for s = 1:2, o = old(old.detector == s, :);  [~, ix] = sort(o.run);  oldC{s} = logical(o.correct(ix)); end
rows = {};
for gg = 0:3
    for by = ["all" "strength" "distance"]
        if by == "all", bins = 1; elseif by == "strength", bins = 1:5; else, bins = 1:6; end
        for b = bins
            m = true(n, 1);
            if gg > 0, m = m & RUN.group == gg; end
            if by == "strength", m = m & sBin == b; elseif by == "distance", m = m & dBin == b; end
            nn = sum(m);
            r = {gg, char(by), b, nn};
            for s = 1:2
                ko = sum(oldC{s}(m));  kn = sum(Lq{s}.cor(m));  co = dasim.internal.wilson(ko, nn);  cn = dasim.internal.wilson(kn, nn);
                r = [r, {ko/nn, co(1), co(2), kn/nn, cn(1), cn(2)}]; %#ok<AGROW>
            end
            % paired difference B+R minus default with the new thresholds
            a = Lq{2}.cor(m);  c = Lq{1}.cor(m);  b10 = sum(a & ~c);  b01 = sum(~a & c);
            [dd, dlo, dhi] = pairedDiff(b10, b01, nn);
            r = [r, {b10, b01, dd, dlo, dhi}]; %#ok<AGROW>
            rows(end+1, :) = r; %#ok<AGROW>
        end
    end
end
T = cell2table(rows, 'VariableNames', {'group','by','bin','runs', 'defOld','defOldLo','defOldHi','defNew','defNewLo','defNewHi', 'brOld','brOldLo','brOldHi','brNew','brNewLo','brNewHi', 'onlyBR','onlyDefault','diffBRminusDef','diffLo','diffHi'});
writetable(T, fullfile(resultsDir, 'monte_carlo_fair_rates.csv'));
end

function [d, lo, hi] = pairedDiff(b10, b01, n)
% difference of paired proportions (b10-b01)/n; 95 % interval from the exact binomial interval of b10 among the b10+b01 discordant runs (Clopper-Pearson by bisection on the beta cdf through betainc)
m = b10 + b01;  d = (b10 - b01) / n;
if m == 0, lo = 0; hi = 0; return, end
pl = cpBound(b10, m, 0.025, true);  pu = cpBound(b10, m, 0.025, false);
lo = (2*pl - 1) * m / n;  hi = (2*pu - 1) * m / n;
end

function p = cpBound(k, m, a, lower)
% exact binomial bound by bisection on the binomial cdf (base MATLAB: betainc)
if lower
    if k == 0, p = 0; return, end
    f = @(p) 1 - betainc(1 - p, m - k + 1, k) - a;      % P(X >= k) = a
else
    if k == m, p = 1; return, end
    f = @(p) betainc(1 - p, m - k, k + 1) - a;           % P(X <= k) = a
end
lo = 0;  hi = 1;
for i = 1:60
    mid = (lo + hi) / 2;
    if lower, if f(mid) < 0, lo = mid; else, hi = mid; end
    else, if f(mid) > 0, lo = mid; else, hi = mid; end
    end
end
p = (lo + hi) / 2;
end
