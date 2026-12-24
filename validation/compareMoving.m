function C = compareMoving(className, cache, tag, devs)
%COMPAREMOVING  Real (Brno) against the OLD (static) and the NEW (moving) simulation, one row per scale-free feature.
%   C = compareMoving("vehicle", cacheDir)           tag "_mov" (default), devices ["A" "B" "B4"] (those that exist)
%   Columns: real dev min/median/max (n), real locked (min/max, n), static simulation A and B, moving simulation (5/50/95 % for every device),
%   and for the moving simulation of device B: how many dev events and how many locked events lie inside its 5-95 % range.
%   The locked recordings were looked at before (not an independent test); only the dev events are used for tuning.
arguments
    className (1,1) string
    cache (1,1) string
    tag (1,1) string = "_mov"
    devs (1,:) string = ["A" "B" "B4"]
end
R = load(fullfile(cache, "real_" + className + ".mat")).R;
role = cellfun(@(f) f.role, R);
isDev = role == "dev";  isLock = role == "locked";
if className == "vehicle"
    feats = ["peakHz" "centroid" "slope" "band1" "band2" "band3" "band4" "passage" "width"];
else
    feats = ["interval" "tau" "peakHz" "centroid" "slope" "band1" "band2" "band3" "passage" "width"];
end
get = @(L, f) cellfun(@(s) val(s, f), L);
sims = struct();                                          % name -> cell of results
for k = ["A" "B"]
    sims.("static" + k) = load(fullfile(cache, "sim_" + className + "_" + k + ".mat")).R;
end
for k = devs
    f = fullfile(cache, "sim_" + className + "_" + k + tag + ".mat");
    if isfile(f), sims.("moving" + k) = load(f).R; end
end
names = string(fieldnames(sims)).';
rows = cell(numel(feats), 1);
for i = 1:numel(feats)
    f = feats(i);
    r = get(R, f);  d = r(isDev);  d = d(~isnan(d));  l = r(isLock);  l = l(~isnan(l));
    row = {f, numel(d), min(d), median(d), max(d), numel(l), min(l), max(l)};
    for n = names
        q = pct(get(sims.(n), f), [5 50 95]);
        row = [row, num2cell(q)]; %#ok<AGROW>
    end
    if isfield(sims, "movingB")
        q = pct(get(sims.movingB, f), [5 95]);
        row = [row, {nnz(d >= q(1) & d <= q(2)), nnz(l >= q(1) & l <= q(2))}]; %#ok<AGROW>
    else
        row = [row, {NaN, NaN}]; %#ok<AGROW>
    end
    rows{i} = row;
end
vn = ["feature" "nDev" "devMin" "devMed" "devMax" "nLocked" "lockMin" "lockMax"];
for n = names, vn = [vn, n + "_5", n + "_50", n + "_95"]; end %#ok<AGROW>
vn = [vn, "devInMovingB", "lockedInMovingB"];
C = cell2table(vertcat(rows{:}), 'VariableNames', cellstr(vn));
C.feature = string(C.feature);
end

function v = val(s, f)
if startsWith(f, "band"), v = s.bandFrac(str2double(extractAfter(f, "band"))); else, v = s.(f); end
if isempty(v), v = NaN; end
end

function q = pct(x, p)
x = sort(x(~isnan(x)));  n = numel(x);
if n == 0, q = nan(size(p)); return, end
if n == 1, q = repmat(x, size(p)); return, end
q = interp1(1:n, x, 1 + (n - 1) * p / 100, 'linear', 'extrap');
end
