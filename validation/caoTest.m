function R = caoTest(dataDir, opts)
%CAOTEST  Event or background on the Cao et al. (2023) phi-OTDR data set, as fixed in CAO_RULES.md (written before any score).
%   R = caoTest("<folder of the data set>")          data folder OUTSIDE the repository (train/ and test/ with the six class folders)
%   Six settings (three detectors x two bands), chosen by AUC on the training part; threshold = 5 % false alarms on the training background; one run on the test part.
%   Two splits: the original one (their train and test folders) and a stricter one grouped by recording day (seven folds).
%   Writes validation/results/cao_*.csv. Sampling rate 12500 Hz (main) or 8000 Hz (Fs=8000, sensitivity). Files are only read (variable data); nothing from the data set is copied.
arguments
    dataDir (1,1) string
    opts.Fs (1,1) double = 12500
    opts.Boot (1,1) double = 2000
    opts.Seed (1,1) double = 4000
end
here = fileparts(mfilename('fullpath'));  addpath(fullfile(fileparts(here), 'toolbox'));
cacheFile = fullfile(tempdir, sprintf('cao_scores_%d.mat', opts.Fs));
cls = ["background" "dig" "knock" "water" "shake" "walk"];
settings = {};  bands = {[8 200], [2 200]};  names = strings(0, 1);
kinds = {"as is", {'EdgeChannels', 0}; "adapted", {'EdgeChannels', 0, 'Smooth', 3}; "blocks", {'EdgeChannels', 0, 'Smooth', 3, 'BlockSeconds', 0.1, 'Pool', 'max'}};
for k = 1:3, for b = 1:2, settings{end+1} = [kinds{k, 2}, {'Band', bands{b}}]; names(end+1, 1) = kinds{k, 1} + " " + mat2str(bands{b}); end, end %#ok<AGROW>
if isfile(cacheFile)
    load(cacheFile, 'T', 'S');
else
    F = [dir(fullfile(dataDir, 'train', '*', '*.mat')); dir(fullfile(dataDir, 'test', '*', '*.mat'))];
    n = numel(F);  S = nan(n, numel(settings));
    split = strings(n, 1);  cl = zeros(n, 1);  date = strings(n, 1);  run = strings(n, 1);
    for i = 1:n
        [~, parent] = fileparts(F(i).folder);  [~, gp] = fileparts(fileparts(F(i).folder));
        split(i) = string(gp);  cl(i) = find(extractAfter(string(parent), 3) == cls);
        nm = string(F(i).name);  date(i) = extractBefore(nm, 7);
        run(i) = extractBefore(erase(nm, ".mat"), "_single_data");
        s = load(fullfile(F(i).folder, F(i).name), 'data');  X = double(s.data).';
        out = dasim.importRecording(X, SamplingRate=opts.Fs, ChannelSpacing=10);
        for j = 1:numel(settings)
            h = dasim.detect(out, settings{j}{:});  S(i, j) = h.score;
        end
        if mod(i, 1000) == 0, fprintf('scored %d / %d\n', i, n); end
    end
    T = table(split, cl, date, run);  save(cacheFile, 'T', 'S');
end
event = T.cl > 1;
%% split 1: original
tr = T.split == "train";  te = T.split == "test";
[res1, per1] = oneSplit(S, event, T, tr, te, names, cls, opts);
%% split 2: grouped by recording day, seven folds
d = unique(T.date);  fold = mod((1:numel(d)) - 1, 7) + 1;  f = zeros(height(T), 1);
for i = 1:numel(d), f(T.date == d(i)) = fold(i); end
pred = nan(height(T), 1);  scoreChosen = nan(height(T), 1);  chosen = strings(7, 1);  thr = zeros(7, 1);  auc = zeros(7, 1);
for k = 1:7
    trk = f ~= k;  tek = f == k;
    [c, th, a] = chooseSetting(S, event, trk);
    scoreChosen(tek) = S(tek, c);  pred(tek) = S(tek, c) > th;  chosen(k) = names(c);  thr(k) = th;  auc(k) = a;
end
R2 = summarise(pred, scoreChosen, event, T.cl, T.run, cls, opts, true(height(T), 1));
folds = table((1:7).', chosen, thr, auc, 'VariableNames', {'fold', 'setting', 'threshold', 'trainAUC'});
%% write
out = fullfile(here, 'results');  tag = sprintf('%d', opts.Fs);
writetable(res1.settingsTrain, fullfile(out, "cao_settings_train_" + tag + ".csv"));
writetable(per1, fullfile(out, "cao_original_" + tag + ".csv"));
writetable(R2, fullfile(out, "cao_daygroups_" + tag + ".csv"));
writetable(folds, fullfile(out, "cao_daygroups_folds_" + tag + ".csv"));
R = struct('original', per1, 'dayGroups', R2, 'folds', folds, 'settingsTrain', res1.settingsTrain, 'chosenOriginal', res1.chosen);
disp(res1.settingsTrain);  disp(per1);  disp(R2);  disp(folds);
end

function [c, th, a] = chooseSetting(S, event, trIdx)
% the setting with the largest AUC (event against background) on the training part; ties go to the first
aucs = zeros(1, size(S, 2));
for j = 1:size(S, 2), aucs(j) = auc2(S(trIdx & event, j), S(trIdx & ~event, j)); end
[a, c] = max(aucs);
bg = sort(S(trIdx & ~event, c));  th = bg(min(numel(bg), ceil((numel(bg) + 1) * 0.95)));
end

function [res, per] = oneSplit(S, event, T, tr, te, names, cls, opts)
aucs = zeros(numel(names), 1);  thrs = zeros(numel(names), 1);  fa = zeros(numel(names), 1);
for j = 1:numel(names)
    aucs(j) = auc2(S(tr & event, j), S(tr & ~event, j));
    bg = sort(S(tr & ~event, j));  thrs(j) = bg(ceil((numel(bg) + 1) * 0.95));
    fa(j) = mean(S(tr & event, j) > thrs(j));
end
res.settingsTrain = table(names, aucs, thrs, fa, 'VariableNames', {'setting', 'trainAUC', 'threshold', 'trainDetectionRate'});
[c, th] = chooseSetting(S, event, tr);  res.chosen = names(c);
pred = nan(height(T), 1);  pred(te) = S(te, c) > th;  sc = nan(height(T), 1);  sc(te) = S(te, c);
per = summarise(pred, sc, event, T.cl, T.run, cls, opts, te);
per.setting = repmat(names(c), height(per), 1);
end

function per = summarise(pred, sc, event, cl, run, cls, opts, mask)
% rows: pooled events, each class, background (false alarms); Wilson and cluster bootstrap over recording runs; AUC pooled
rows = ["events (pooled)", cls(2:end), "background (false alarms)"];
sel = {mask & event, mask & cl == 2, mask & cl == 3, mask & cl == 4, mask & cl == 5, mask & cl == 6, mask & ~event};
n = zeros(numel(rows), 1);  k = n;  p = n;  wl = n;  wh = n;  bl = n;  bh = n;
runs = unique(run(mask));  [~, ridx] = ismember(run(mask), runs);  idxAll = find(mask);
rng(opts.Seed);  B = opts.Boot;  boot = zeros(B, numel(rows) + 1);
members = accumarray(ridx, (1:numel(ridx)).', [], @(v) {v});
for b = 1:B
    r = randi(numel(runs), numel(runs), 1);  ii = idxAll(vertcat(members{r}));
    for q = 1:numel(rows)
        m = ismember(ii, find(sel{q}));  boot(b, q) = mean(pred(ii(m)));
    end
    boot(b, end) = auc2(sc(ii(event(ii))), sc(ii(~event(ii))));
end
for q = 1:numel(rows)
    v = pred(sel{q});  n(q) = numel(v);  k(q) = sum(v);  p(q) = k(q) / n(q);
    z = 1.96;  c0 = (p(q) + z^2 / (2 * n(q))) / (1 + z^2 / n(q));  w = z * sqrt(p(q) * (1 - p(q)) / n(q) + z^2 / (4 * n(q)^2)) / (1 + z^2 / n(q));
    wl(q) = c0 - w;  wh(q) = c0 + w;  bl(q) = prctl(boot(:, q), 2.5);  bh(q) = prctl(boot(:, q), 97.5);
end
a = auc2(sc(mask & event), sc(mask & ~event));
per = table(rows(:), n, k, p, wl, wh, bl, bh, 'VariableNames', {'group', 'n', 'alarms', 'rate', 'wilsonLow', 'wilsonHigh', 'runBootLow', 'runBootHigh'});
per.AUC = repmat(a, height(per), 1);  per.AUCrunBootLow = repmat(prctl(boot(:, end), 2.5), height(per), 1);  per.AUCrunBootHigh = repmat(prctl(boot(:, end), 97.5), height(per), 1);
per.runs = repmat(numel(runs), height(per), 1);
end

function a = auc2(pos, neg)
% Mann-Whitney AUC with ties counted one half
if isempty(pos) || isempty(neg), a = NaN; return, end
x = [pos(:); neg(:)];  [xs, o] = sort(x);  r = zeros(size(x));  i = 1;  nn = numel(x);  rk = zeros(nn, 1);
while i <= nn
    j = i;  while j < nn && xs(j + 1) == xs(i), j = j + 1; end
    rk(i:j) = (i + j) / 2;  i = j + 1;
end
r(o) = rk;  a = (sum(r(1:numel(pos))) - numel(pos) * (numel(pos) + 1) / 2) / (numel(pos) * numel(neg));
end

function v = prctl(x, p)
x = sort(x(~isnan(x)));  v = x(max(1, min(numel(x), ceil(p / 100 * numel(x)))));
end
