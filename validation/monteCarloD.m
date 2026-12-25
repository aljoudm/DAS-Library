function T = monteCarloD(dirA, dirD, resultsDir)
%MONTECARLOD  Group 3 of the Monte Carlo with noise model A (old, saved blocks) against model D (Addendum 2 of MONTE_CARLO_RULES.md), same runs, same seeds, thresholds by the Addendum-1 rule.
%   Everything is computed from the saved scores: threshold per device, group, detector from the SET half of the 100 background runs per distance (k = ceil(51*0.95)), false alarms on the CHECK half, then all event runs.
%   Writes results/monte_carlo_D_*.csv. Groups 1 and 2 are read from the old blocks (unchanged).
arguments
    dirA (1,1) string = fullfile(tempdir, 'monte_carlo')
    dirD (1,1) string = fullfile(tempdir, 'monte_carlo_D')
    resultsDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
end
limit = [20 15 30];  q = 0.05;
for ver = ["A" "D"]
    RUN = table();  rowsFA = {};  thr = cell(3, 3, 2);
    for d = 1:3
        for g = 1:3
            dd = dirA;  if ver == "D" && g == 3, dd = dirD; end
            B = load(fullfile(dd, sprintf('block_d%d_g%d.mat', d, g)));  RUN = [RUN; B.mine]; %#ok<AGROW>
            distGrid = B.distGrid;  nb = numel(distGrid);
            for s = 1:2
                al = cat(2, B.bgCal(:, :, s), B.bgTest(:, :, s));  setH = al(:, 1:2:end);  chk = al(:, 2:2:end);
                t = zeros(1, nb);  fa = 0;  n = 0;
                for j = 1:nb
                    x = sort(setH(j, :));  k = ceil((numel(x) + 1) * (1 - q));  t(j) = x(min(k, numel(x)));  fa = fa + sum(chk(j, :) > t(j));  n = n + size(chk, 2);
                end
                ci = dasim.internal.wilson(fa, n);  rowsFA(end+1, :) = {char(ver), d, g, s, fa, n, fa/n, ci(1), ci(2)}; %#ok<AGROW>
                thr{d, g, s} = t;
            end
        end
    end
    RUN = sortrows(RUN, 'run');  n = height(RUN);
    cor = false(n, 2);  det = false(n, 2);
    for s = 1:2
        sc = RUN.scoreDefault;  dist = RUN.distDefault;  if s == 2, sc = RUN.scoreB;  dist = RUN.distB; end
        th = nan(n, 1);
        for d = 1:3, for g = 1:3, m = RUN.device == d & RUN.group == g;  th(m) = exp(interp1(distGrid, log(thr{d, g, s}), RUN.distance(m))); end, end
        det(:, s) = sc > th;  cor(:, s) = sc > th & dist <= limit(RUN.device).';
    end
    if ver == "A", RA = RUN;  CA = cor;  DA = det;  FAA = rowsFA; else, RD = RUN;  CD = cor;  DD = det;  FAD = rowsFA; end
end
if ~isequal(RA.run, RD.run) || ~isequal(RA.seed, RD.seed) || ~isequal(RA.strength, RD.strength), error('monteCarloD:mismatch', 'The runs of A and D are not the same.'); end
for g = [1 2], if ~isequal(CA(RA.group == g, :), CD(RD.group == g, :)), error('monteCarloD:groups', 'Groups 1 and 2 changed.'); end, end
FA = cell2table([FAA; FAD], 'VariableNames', {'model','device','group','detector','falseAlarms','checkRuns','rate','lo','hi'});  writetable(FA(FA.group == 3, :), fullfile(resultsDir, 'monte_carlo_D_falsealarms.csv'));
sEdges = logspace(log10(0.02), log10(3), 6);  sBin = discretize(RA.strength, sEdges);  dBin = discretize(RA.distance, [0:5:25 30.0001]);
g3 = RA.group == 3;  rows = {};
levels = struct('by', {"all", "strength", "distance", "device", "type"}, 'bins', {1, 1:5, 1:6, 1:3, 1:8});
for lv = levels
    for b = lv.bins
        m = g3;
        switch lv.by, case "strength", m = m & sBin == b; case "distance", m = m & dBin == b; case "device", m = m & RA.device == b; case "type", m = m & RA.event == b; end
        nn = sum(m);  if nn == 0, continue, end
        r = {char(lv.by), b, nn};
        for s = 1:2
            ka = sum(CA(m, s));  kd = sum(CD(m, s));  ca = dasim.internal.wilson(ka, nn);  cd = dasim.internal.wilson(kd, nn);
            b10 = sum(CD(m, s) & ~CA(m, s));  b01 = sum(~CD(m, s) & CA(m, s));  [dl, lo, hi] = pairedDiff(b10, b01, nn);
            r = [r, {ka/nn, ca(1), ca(2), kd/nn, cd(1), cd(2), dl, lo, hi}]; %#ok<AGROW>
        end
        rows(end+1, :) = r; %#ok<AGROW>
    end
end
nm = {'by','bin','runs'};  for s = ["def" "br"], nm = [nm, s + ["A" "ALo" "AHi" "D" "DLo" "DHi" "Change" "ChangeLo" "ChangeHi"]]; end %#ok<AGROW>
T = cell2table(rows, 'VariableNames', nm);  writetable(T, fullfile(resultsDir, 'monte_carlo_D_group3.csv'));
% all 10,002 runs, McNemar B+R vs default, eta squared, strongest fifth, A against D
rows = {};
for ver = ["A" "D"]
    C = CA;  if ver == "D", C = CD; end
    for sub = ["all" "group3 only"]
        m = true(height(RA), 1);  if sub == "group3 only", m = g3; end
        n = sum(m);  for s = 1:2, ci = dasim.internal.wilson(sum(C(m, s)), n);  rows(end+1, :) = {char(ver), char(sub), s, n, sum(C(m, s)) / n, ci(1), ci(2)}; end %#ok<AGROW>
        b10 = sum(C(m, 2) & ~C(m, 1));  b01 = sum(~C(m, 2) & C(m, 1));  [dl, lo, hi] = pairedDiff(b10, b01, n);
        rows(end+1, :) = {char(ver), char(sub), 3, n, dl, lo, hi}; %#ok<AGROW>        % detector 3 = paired difference B+R minus default
    end
    top = RA.strength >= quantile(RA.strength, 0.8);
    for s = 1:2, ci = dasim.internal.wilson(sum(C(top, s)), sum(top));  rows(end+1, :) = {char(ver), 'strongest fifth (all groups)', s, sum(top), sum(C(top, s)) / sum(top), ci(1), ci(2)}; end %#ok<AGROW>
end
Ov = cell2table(rows, 'VariableNames', {'model','subset','detector','runs','rate','lo','hi'});  writetable(Ov, fullfile(resultsDir, 'monte_carlo_D_overall.csv'));
F = table();
facs = {'strength', sBin; 'group', RA.group; 'distance', dBin; 'type', RA.event; 'device', RA.device};
for ver = ["A" "D"]
    C = CA;  if ver == "D", C = CD; end
    for s = 1:2
        y = double(C(:, s));  tot = sum((y - mean(y)).^2);
        for k = 1:size(facs, 1)
            f = facs{k, 2};  u = unique(f(~isnan(f)));  mu = arrayfun(@(l) mean(y(f == l)), u);  nl = arrayfun(@(l) sum(f == l), u);
            F = [F; table(string(ver), s, string(facs{k, 1}), sum(nl .* (mu - mean(y)).^2) / tot, max(mu) - min(mu), 'VariableNames', {'model','detector','factor','etaSquared','spread'})]; %#ok<AGROW>
        end
    end
end
writetable(F, fullfile(resultsDir, 'monte_carlo_D_factors.csv'));
disp(Ov);  disp(T(T.by == "all" | T.by == "strength", {'by','bin','runs','brA','brALo','brAHi','brD','brDLo','brDHi','brChange','brChangeLo','brChangeHi'}));  disp(FA(FA.group == 3, :));  disp(F);
end

function [d, lo, hi] = pairedDiff(b10, b01, n)
m = b10 + b01;  d = (b10 - b01) / n;
if m == 0, lo = 0; hi = 0; return, end
pl = cpBound(b10, m, 0.025, true);  pu = cpBound(b10, m, 0.025, false);  lo = (2*pl - 1) * m / n;  hi = (2*pu - 1) * m / n;
end
function p = cpBound(k, m, a, lower)
if lower
    if k == 0, p = 0; return, end
    f = @(p) 1 - betainc(1 - p, m - k + 1, k) - a;
else
    if k == m, p = 1; return, end
    f = @(p) betainc(1 - p, m - k, k + 1) - a;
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
