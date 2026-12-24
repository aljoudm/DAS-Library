function [C, Pmap] = compareClass(className, cache)
%COMPARECLASS  Real (Brno) versus simulated feature ranges for one class, and a proposal made from the "dev" recordings only.
%   [C, Pmap] = compareClass("walking", cacheDir)   needs the cached real_*.mat and sim_*_A/B.mat (see runValidation).
%   C: table, one row per feature: real dev (min, median, max, n), real locked (min, median, max, n), simulated A and B (5 %, median, 95 %),
%      and how many locked events fall inside the simulated 5-95 % range of A and of B and inside the dev range (widened by 10 % of its width).
%   Pmap: for the parameters of dasim.internal.eventParams that a feature measures, a straight-line fit feature = a + b*parameter on the
%      simulated windows (device B), its R^2, the CURRENT range, the range implied by the dev events (inverse of the fit, min-max
%      of the dev events widened by 10 %), and whether the locked events fall inside the current and inside the proposed range.
R = load(fullfile(cache, "real_" + className + ".mat")).R;
SA = load(fullfile(cache, "sim_" + className + "_A.mat")).R;
SB = load(fullfile(cache, "sim_" + className + "_B.mat")).R;
role = cellfun(@(f) f.role, R);
if className == "running"          % one recording only: events with an even curve number tune, the others are held out (weak evidence)
    cv = cellfun(@(f) f.curve, R);  role = repmat("locked", size(cv));  role(mod(cv, 2) == 0) = "dev";
end
isDev = role == "dev";  isLock = role == "locked";
if className == "vehicle"
    feats = ["peakHz" "centroid" "slope" "band1" "band2" "band3" "band4" "passage" "width"];
else
    feats = ["interval" "intervalIQR" "tau" "burstFWHM" "peakHz" "centroid" "slope" "band1" "band2" "band3" "band4" "passage" "width"];
end
get = @(L, f) cellfun(@(s) val(s, f), L);
rows = cell(numel(feats), 1);
for i = 1:numel(feats)
    f = feats(i);
    r = get(R, f);  sa = get(SA, f);  sb = get(SB, f);
    d = r(isDev);  d = d(~isnan(d));  l = r(isLock);  l = l(~isnan(l));
    pa = pct(sa, [5 50 95]);  pb = pct(sb, [5 50 95]);
    dr = [min(d) max(d)];  if isempty(d), dr = [NaN NaN]; end
    wide = dr + 0.1 * diff(dr) * [-1 1];
    rows{i} = {f, numel(d), min(d), median(d), max(d), numel(l), min(l), median(l), max(l), pa(1), pa(2), pa(3), pb(1), pb(2), pb(3), ...
        nnz(l >= pa(1) & l <= pa(3)), nnz(l >= pb(1) & l <= pb(3)), nnz(l >= wide(1) & l <= wide(2))};
end
C = cell2table(vertcat(rows{:}), 'VariableNames', {'feature','nDev','devMin','devMed','devMax','nLocked','lockMin','lockMed','lockMax', ...
    'simA5','simAmed','simA95','simB5','simBmed','simB95','lockedInA','lockedInB','lockedInDev'});
C.feature = string(C.feature);

% parameter proposal
pairs = {};
switch className
    case {"walking", "running"}
        pairs = {"StepInterval", "interval"; "RingFrequency", "peakHz"; "DecayTime", "tau"};
    case "vehicle"
        pairs = {"EngineFrequency", "peakHz"};
end
P = dasim.internal.eventParams(className);
pr = cell(size(pairs, 1), 1);
for i = 1:size(pairs, 1)
    pn = pairs{i, 1};  f = pairs{i, 2};
    prm = cellfun(@(s) s.params.(pn), SB);  y = get(SB, f);
    ok = ~isnan(y);
    c = polyfit(prm(ok), y(ok), 1);                              % robust: drop windows whose residual exceeds 4 robust sigma, refit once
    res = y - polyval(c, prm);  sg = 1.4826 * median(abs(res(ok) - median(res(ok))));
    ok = ok & abs(res) <= 4 * max(sg, eps);
    c = polyfit(prm(ok), y(ok), 1);  yh = polyval(c, prm(ok));
    r2 = 1 - sum((y(ok) - yh).^2) / sum((y(ok) - mean(y(ok))).^2);
    r = get(R, f);  d = r(isDev);  d = d(~isnan(d));  l = r(isLock);  l = l(~isnan(l));
    inv = @(v) (v - c(2)) / c(1);          % c = [slope intercept]
    cur = P.Range.(pn);
    if r2 >= 0.5 && ~isempty(d)
        pd = sort(inv(d));  w = max(pd) - min(pd);  prop = [max(min(pd) - 0.1*w, 0), max(pd) + 0.1*w];
        pl = inv(l);
        inCur = nnz(pl >= cur(1) & pl <= cur(2));  inProp = nnz(pl >= prop(1) & pl <= prop(2));
    else
        prop = [NaN NaN];  pl = inv(l);  inCur = nnz(pl >= cur(1) & pl <= cur(2));  inProp = NaN;
    end
    pr{i} = {className, pn, f, r2, cur(1), cur(2), prop(1), prop(2), numel(l), inCur, inProp};
end
if isempty(pr)
    Pmap = table();
else
    Pmap = cell2table(vertcat(pr{:}), 'VariableNames', {'class','parameter','feature','R2','curLo','curHi','propLo','propHi','nLocked','lockedInCurrent','lockedInProposed'});
end
end

function v = val(s, f)
if startsWith(f, "band")
    v = s.bandFrac(str2double(extractAfter(f, "band")));
else
    v = s.(f);
end
if isempty(v), v = NaN; end
end

function q = pct(x, p)
x = sort(x(~isnan(x)));  n = numel(x);
if n == 0, q = nan(size(p)); return, end
q = interp1(1:n, x, 1 + (n - 1) * p / 100, 'linear', 'extrap');
if n == 1, q = repmat(x, size(p)); end
end
