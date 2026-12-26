function out = multiAlarm(root, stage)
%MULTIALARM  Part 3 of the task (rules: MULTI_ALARM_RULES.md, written before any score).  stage "failures": why the basic detector v0 misses events (step 1);  stage "nested": the multi-alarm detector
%   by nested leave-one-recording-out over all 16 recordings, with the basic detector v0 on the same units (steps 2-6).  All 16 recordings were seen before.
arguments
    root (1,1) string = string(getenv("DASIM_BRNO_DIR"))
    stage (1,1) string {mustBeMember(stage, ["failures" "nested"])} = "nested"
end
resDir = fullfile(fileparts(mfilename('fullpath')), 'results');
S = setup(root);
switch stage
    case "failures", out = failures(S, resDir);
    case "nested",   out = nested(S, resDir);
end
end

% ------------------------------------------------------------------------------------------------ setup
function S = setup(root)
f = fullfile(tempdir, 'cross_baseline2', 'multi_setup.mat');
if isfile(f), S = load(f).S;  return, end
D = tileData(root);  R = D.R;  T = D.T;
H = load(fullfile(tempdir, 'cross_baseline2', 'hidden_masks.mat'));
mk = @(n, ty, bd, pl, bs, pe, zn, mi) struct('name', n, 'type', ty, 'band', bd, 'pool', pl, 'base', bs, 'persist', pe, 'zones', zn, 'mirror', mi, 'band2', 0, 'dp', 0);
V0 = mk("v0", "classic", 1, "mean", false, 1, 1, false);
Sc = [tileScores(D, "dev", V0); tileScores(D, "seen", V0); tileScores(D, "final", V0)];
isQ = T.kind == "quiet" & T.hiddenShare <= 0.05 & ~T.edge;
U = D.U;  ok = ~isnan(U.tile);
sp = R.spacing(1);
% per unit: chance level p (share of allowed channel x block cells within 10 m of the path at that block), rows of the path
pU = nan(height(U), 1);
for u = find(ok).'
    q = U.rec(u);  wr = R.wr(q);  t = U.tile(u);  c0 = T.c0(t);  pth = D.paths{U.path(u)};  allowed = (c0 + 8):(c0 + 291);  sh = zeros(1, 16);
    for bb = 1:16
        ib = pth(:, 1) >= (bb - 1) * wr / 16 - wr / 8 & pth(:, 1) <= bb * wr / 16 + wr / 8;
        if any(ib), d = min(abs(allowed(:) - pth(ib, 2).'), [], 2) * sp;  sh(bb) = mean(d <= 10); end
    end
    pU(u) = mean(sh);
end
S = struct('D', D, 'R', R, 'T', T, 'H', H, 'Sc', Sc, 'isQ', isQ, 'U', U, 'ok', ok, 'sp', sp, 'pU', pU);
save(f, 'S', '-v7.3');
end

function thr = ceilRule(x, q)
x = sort(x(:));  n = numel(x);  if n < 1, thr = Inf; return, end
thr = x(min(n, ceil((n + 1) * q)));
end

function d = nearDist(pth, C, wr, b, sp)
% distance [m] of cable channel C to the path at block b (b = 0: whole piece, any time)
if b == 0, d = min(abs(pth(:, 2) - C)) * sp;  return, end
r1 = (b - 1) * wr / 16 - wr / 8;  r2 = b * wr / 16 + wr / 8;  inb = pth(:, 1) >= r1 & pth(:, 1) <= r2;
if any(inb), d = min(abs(pth(inb, 2) - C)) * sp; else, d = Inf; end
end

function E0 = baseE0(S, q, band, exclude)
% quiet energy of every channel from the quiet (channel, piece) entries of the OTHER recordings of the same day (all roles), excluding recording q (and `exclude`)
D = S.D;  R = S.R;  nch = R.nch(q);  others = find(R.day == R.day(q) & ~ismember((1:height(R)).', [q; exclude(:)])).';  Em = nan(nch, 0);
for r = others
    for p = 1:R.nP(r)
        qm = D.quietEntry{r}(1:min(nch, R.nch(r)), p);  if ~any(qm), continue, end
        B = double(D.blk{r}{p}(1:nch, :, band));  e = mean(B, 2);  e(~qm) = NaN;  Em(:, end+1) = e; %#ok<AGROW>
    end
end
E0 = median(Em, 2, 'omitnan');  E0(isnan(E0)) = median(E0, 'omitnan');
end

% ------------------------------------------------------------------------------------------------ step 1
function out = failures(S, resDir)
D = S.D;  R = S.R;  T = S.T;  U = S.U;  sp = S.sp;  Sc = S.Sc;  nR = height(R);
thr = zeros(nR, 1);  for h = 1:nR, thr(h) = ceilRule(Sc.score(S.isQ(Sc.tile) & T.rec(Sc.tile) ~= h), 0.95); end
scOf = nan(height(T), 1);  kOf = nan(height(T), 1);  scOf(Sc.tile) = Sc.score;  kOf(Sc.tile) = Sc.k;
E0 = cell(nR, 1);  for q = 1:nR, E0{q} = baseE0(S, q, 1, []); end
rows = {};
key = string(U.rec) + "_" + string(U.curve) + "_" + string(U.piece);
[ukeys, ~, ic] = unique(key);
for g = 1:numel(ukeys)
    us = find(ic == g & S.ok).';  if isempty(us), continue, end
    found = false;  best = [];  bestScore = -Inf;
    for u = us
        t = U.tile(u);  q = U.rec(u);  Cw = T.c0(t) + kOf(t) - 1;  det = scOf(t) > thr(q);  d = nearDist(D.paths{U.path(u)}, Cw, R.wr(q), 0, sp);
        if det && d <= 10, found = true; end
        if scOf(t) > bestScore, bestScore = scOf(t);  best = u; end
    end
    q = U.rec(best);  p = U.piece(best);  t = U.tile(best);  Cw = T.c0(t) + kOf(t) - 1;  det = scOf(t) > thr(q);
    other = false;
    for u2 = find(U.rec == q & U.piece == p & U.curve ~= U.curve(best) & S.ok).'
        if nearDist(D.paths{U.path(u2)}, Cw, R.wr(q), 0, sp) <= 10, other = true; break, end
    end
    hid = any(S.H.hidMask{q}(max(1, Cw - 2):min(R.nch(q), Cw + 2), p));
    loud = E0{q}(Cw) > 3 * median(E0{q});
    if found, reason = "found";
    elseif other, reason = "other labelled event";
    elseif hid, reason = "unlabelled activity";
    elseif loud, reason = "loud channel";
    else, reason = "weak signal / not explained"; end
    rows(end+1, :) = {extractBefore(R.name(q), "_20"), U.class(best), U.curve(best), p, det, reason}; %#ok<AGROW>
end
F = cell2table(rows, 'VariableNames', {'recording','class','curve','piece','detected','reason'});  F.recording = string(F.recording);  F.class = string(F.class);  F.reason = string(F.reason);
writetable(F, fullfile(resDir, 'multi_failures_units.csv'));
miss = F(F.reason ~= "found", :);
byRec = groupsummary(F, 'recording', 'sum', 'detected');  T1 = table();
reasons = ["other labelled event" "unlabelled activity" "loud channel" "weak signal / not explained"];
recs = unique(F.recording, 'stable');
for r = recs.'
    m = F.recording == r;  nU = sum(m);  nF = sum(F.reason(m) == "found");  row = table(r, nU, nF, 'VariableNames', {'recording', 'units', 'found'});
    for k = 1:4, row.(matlab.lang.makeValidName(reasons(k))) = sum(F.reason(m) == reasons(k)); end
    row.missedDetectedWrongPlace = sum(m & F.reason ~= "found" & F.detected);  row.missedNotDetected = sum(m & F.reason ~= "found" & ~F.detected);
    T1 = [T1; row]; %#ok<AGROW>
end
tot = table("ALL", sum(T1.units), sum(T1.found), 'VariableNames', {'recording', 'units', 'found'});
for k = 1:4, tot.(matlab.lang.makeValidName(reasons(k))) = sum(T1.(matlab.lang.makeValidName(reasons(k)))); end
tot.missedDetectedWrongPlace = sum(T1.missedDetectedWrongPlace);  tot.missedNotDetected = sum(T1.missedNotDetected);
T1 = [T1; tot];
writetable(T1, fullfile(resDir, 'multi_failures_by_recording.csv'));  disp(T1);
out = struct('F', F, 'T1', T1, 'thr', thr);
end

% ------------------------------------------------------------------------------------------------ steps 2-6
function out = nested(S, resDir)
D = S.D;  R = S.R;  T = S.T;  U = S.U;  sp = S.sp;  Sc = S.Sc;  nR = height(R);
f = fullfile(tempdir, 'cross_baseline2', 'multi_nested_raw.mat');
uIdx = find(S.ok);  nu = numel(uIdx);  urec = U.rec(uIdx);  upiece = U.piece(uIdx);  utile = U.tile(uIdx);
grid = struct('band', {}, 'lw', {}, 'sep', {}, 'persist', {}, 'base', {});
for b = [1 2], for lw = [50 100], for sep = [10 20], for pe = [1 5], for bs = [false true]
    grid(end+1) = struct('band', b, 'lw', lw, 'sep', sep, 'persist', pe, 'base', bs); %#ok<AGROW>
end, end, end, end, end
nO = numel(grid);  Ks = [1 3 5 Inf];
if isfile(f)
    Q = load(f);  FK = Q.FK;  NA = Q.NA;  MD = Q.MD;  THR = Q.THR;  QF = Q.QF;
else
    FK = nan(nO, nR, nu, 4);  NA = nan(nO, nR, nu);  MD = nan(nO, nR, nu);  THR = nan(nO, nR, nR);  QF = nan(nO, nR, 2);
    E0c = cell(nR, 2);  for q = 1:nR, for bd = 1:2, E0c{q, bd} = baseE0(S, q, bd, []); end, end
    [ogs, ~, ogi] = unique([[grid.band]; [grid.lw]; [grid.persist]; [grid.base]].', 'rows');
    t0 = tic;
    for og = 1:size(ogs, 1)
        band = ogs(og, 1);  lw = ogs(og, 2);  pe = ogs(og, 3);  bs = logical(ogs(og, 4));
        Z = fieldsFor(S, band, lw, pe, bs, E0c);
        tmax = nan(height(T), 1);
        for t = 1:height(T), z = Z{T.rec(t)}{T.piece(t)};  tmax(t) = max(z((T.c0(t) + 8):(T.c0(t) + 291), :), [], 'all'); end
        for o = find(ogi(:).' == og)
            P = struct('LocalWindow', lw, 'Smooth', 5, 'Persist', pe, 'MinSep', max(1, round(grid(o).sep / sp)), 'Threshold', [], 'MaxAlarms', Inf, 'Join', 5, 'Edge', 8);
            for h = 1:nR
                for r = 1:nR
                    ex = unique([h r]);  qm = S.isQ & ~ismember(T.rec, ex);  thr = ceilRule(tmax(qm), 0.95);  THR(o, h, r) = thr;
                    us = find(urec == r).';  if isempty(us), continue, end
                    P.Threshold = thr;  cache = containers.Map('KeyType', 'double', 'ValueType', 'any');
                    for ui = us
                        p = upiece(ui);
                        if ~isKey(cache, p), cache(p) = dasim.internal.alarmsFromBlocks([], P, double(Z{r}{p})); end
                        A = cache(p);  c0 = T.c0(utile(ui));  u = uIdx(ui);  pth = D.paths{U.path(u)};  wr = R.wr(r);
                        ch = [A.channel];  sel = ch >= c0 + 8 & ch <= c0 + 291;  A = A(sel);
                        NA(o, h, ui) = numel(A);  dd = inf(1, numel(A));
                        for a = 1:numel(A), dd(a) = nearDist(pth, A(a).channel, wr, A(a).block, sp); end
                        for k = 1:4, FK(o, h, ui, k) = any(dd(1:min(numel(dd), Ks(k))) <= 10); end
                        MD(o, h, ui) = min([dd Inf]);
                    end
                end
                % false alarms of the held-out recording h on its own quiet tiles at its own threshold
                qh = find(S.isQ & T.rec == h);  QF(o, h, 1) = mean(tmax(qh) > THR(o, h, h));  QF(o, h, 2) = numel(qh);
            end
            fprintf('multiAlarm: option %d/%d done (%.0f s)\n', o, nO, toc(t0));
        end
    end
    save(f, 'FK', 'NA', 'MD', 'THR', 'QF', 'grid', '-v7.3');
end
% ---- nested choice: for held-out h, the option with the highest found rate (first 3 alarms, either copy) on the other recordings
gU = findgroups(string(urec) + "_" + string(U.curve(uIdx)) + "_" + string(upiece));  nG = max(gU);
grec = accumarray(gU, urec, [], @(x) x(1));
Sel = zeros(nR, 1);  trainScore = nan(nO, nR);
for h = 1:nR
    for o = 1:nO
        tot = 0;  hit = 0;
        for r = [1:h-1, h+1:nR]
            gi = find(grec == r).';  
            for g = gi
                m = gU == g;  tot = tot + 1;  hit = hit + any(squeeze(FK(o, h, m, 2)) == 1);
            end
        end
        trainScore(o, h) = hit / max(tot, 1);
    end
    [~, Sel(h)] = max(trainScore(:, h));
end
% ---- results on the held-out recordings (either copy), v0 on the same units
thr0 = zeros(nR, 1);  scOf = nan(height(T), 1);  kOf = nan(height(T), 1);  scOf(Sc.tile) = Sc.score;  kOf(Sc.tile) = Sc.k;
for h = 1:nR, thr0(h) = ceilRule(Sc.score(S.isQ(Sc.tile) & T.rec(Sc.tile) ~= h), 0.95); end
rows = {};
for ui = 1:nu
    h = urec(ui);  o = Sel(h);  t = utile(ui);  u = uIdx(ui);  Cw = T.c0(t) + kOf(t) - 1;
    d0 = nearDist(D.paths{U.path(u)}, Cw, R.wr(h), 0, sp);  det0 = scOf(t) > thr0(h);
    nal = NA(o, h, ui);  p = S.pU(u);
    rows(end+1, :) = {gU(ui), h, string(extractBefore(R.name(h), "_20")), U.class(u), U.copy(u), U.curve(u), upiece(ui), o, nal, squeeze(FK(o, h, ui, 1)), squeeze(FK(o, h, ui, 2)), squeeze(FK(o, h, ui, 3)), squeeze(FK(o, h, ui, 4)), MD(o, h, ui), p, ...
        1 - (1 - p)^min(nal, 1), 1 - (1 - p)^min(nal, 3), 1 - (1 - p)^min(nal, 5), 1 - (1 - p)^nal, det0, det0 & d0 <= 10, d0}; %#ok<AGROW>
end
UT = cell2table(rows, 'VariableNames', {'group','rec','recording','class','copy','curve','piece','option','alarms','found1','found3','found5','foundAll','bestDist','p','chance1','chance3','chance5','chanceAll','v0detected','v0found','v0dist'});
UT.class = string(UT.class);  UT.copy = string(UT.copy);
writetable(UT, fullfile(resDir, 'multi_units.csv'));
opt = struct2table(grid);  opt.chosenFor = arrayfun(@(o) join(string(find(Sel == o)'), " "), (1:nO).');  writetable(opt, fullfile(resDir, 'multi_options.csv'));
tr = array2table(trainScore, 'VariableNames', "heldOut" + (1:nR));  writetable(tr, fullfile(resDir, 'DETECTOR_ATTEMPTS_MULTI_trainscores.csv'));
Fq = array2table([(1:nR).', Sel, arrayfun(@(h) QF(Sel(h), h, 1), (1:nR).'), arrayfun(@(h) QF(Sel(h), h, 2), (1:nR).')], 'VariableNames', {'heldOut', 'option', 'quietTileAlarmShare', 'quietTiles'});
Fq.recording = string(extractBefore(R.name, "_20"));  writetable(Fq, fullfile(resDir, 'multi_quiet_false_alarms.csv'));
out = struct('UT', UT, 'Sel', Sel, 'grid', grid, 'trainScore', trainScore, 'QF', Fq);
summariseMulti(UT, resDir);
mirrorJudge(S, grid, Sel, THR, resDir);
end

function Z = fieldsFor(S, band, lw, pe, bs, E0c)
D = S.D;  R = S.R;  nR = height(R);  Z = cell(nR, 1);
P = struct('LocalWindow', lw, 'Smooth', 5, 'Persist', pe, 'Edge', 8);
for q = 1:nR
    Z{q} = cell(R.nP(q), 1);  E0 = E0c{q, band};
    for p = 1:R.nP(q)
        Eb = double(D.blk{q}{p}(:, :, band));
        if bs, Eb = Eb ./ max(E0, 0.01 * median(E0)); end
        Z{q}{p} = single(dasim.internal.alarmField(Eb, P));
    end
end
end

function summariseMulti(UT, resDir)
% either copy: a curve x piece is found/detected if either copy is; chance of either = 1 - prod(1 - chance of copies)
[g, ia] = unique(UT.group);  n = numel(g);  gi = arrayfun(@(x) find(UT.group == x), g, 'UniformOutput', false);
E = table(g, UT.rec(ia), UT.recording(ia), UT.class(ia), 'VariableNames', {'group', 'rec', 'recording', 'class'});
for nm = ["found1" "found3" "found5" "foundAll" "v0detected" "v0found"], E.(nm) = cellfun(@(ix) any(UT.(nm)(ix) == 1), gi); end
for nm = ["chance1" "chance3" "chance5" "chanceAll"], E.(nm) = cellfun(@(ix) 1 - prod(1 - UT.(nm)(ix)), gi); end
E.alarms = cellfun(@(ix) mean(UT.alarms(ix)), gi);
rn = E.recording;  E.set = repmat("other", n, 1);
E.set(ismember(rn, ["manipulation" "openingclosing"])) = "A manipulation+openingclosing";
E.set(ismember(rn, ["longboard" "longboardroad" "regularshit"])) = "B longboard+longboardroad+regularshit";
E.set(ismember(rn, ["walking" "walking2" "running"])) = "C walking+running";
E.set(ismember(rn, ["auto" "auto2" "auto4"])) = "D cars";
E.set(ismember(rn, ["fence" "kopani_plot" "plot" "reconstruction1"])) = "E fence, plots, construction";
writetable(E, fullfile(resDir, 'multi_events.csv'));
rng(3);  rows = {};
levels = {"all", true(n, 1)};
for s = unique(E.set).', levels(end+1, :) = {"set " + s, E.set == s}; end %#ok<AGROW>
for s = unique(E.recording).', levels(end+1, :) = {"rec " + s, E.recording == s}; end %#ok<AGROW>
for s = unique(E.class).', levels(end+1, :) = {"class " + s, E.class == s}; end %#ok<AGROW>
for i = 1:size(levels, 1)
    m = levels{i, 2};  if sum(m) == 0, continue, end
    recs = unique(E.rec(m));  nrec = numel(recs);
    row = {char(levels{i, 1}), sum(m), nrec, mean(E.alarms(m))};
    for nm = ["found1" "found3" "found5" "foundAll" "v0found" "v0detected"]
        v = E.(nm)(m);  k = sum(v);  ci = dasim.internal.wilson(k, numel(v));
        bs = zeros(2000, 1);  for b = 1:2000, rr = recs(randi(nrec, nrec, 1));  vv = [];  for r = rr(:).', vv = [vv; E.(nm)(m & E.rec == r)]; end, bs(b) = mean(vv); end %#ok<AGROW>
        row = [row, {mean(v), quantile(bs, 0.025), quantile(bs, 0.975), ci(1), ci(2)}]; %#ok<AGROW>
    end
    for nm = ["chance1" "chance3" "chance5" "chanceAll"], row = [row, {mean(E.(nm)(m))}]; end %#ok<AGROW>
    rows(end+1, :) = row; %#ok<AGROW>
end
nm = {'level', 'units', 'recordings', 'alarmsPerTile'};
for s = ["found1" "found3" "found5" "foundAll" "v0found" "v0detected"], nm = [nm, s + ["" "LoRec" "HiRec" "LoWilson" "HiWilson"]]; end %#ok<AGROW>
nm = [nm, {'chance1', 'chance3', 'chance5', 'chanceAll'}];
Sm = cell2table(rows, 'VariableNames', nm);  writetable(Sm, fullfile(resDir, 'multi_summary.csv'));
disp(Sm(:, {'level', 'units', 'recordings', 'alarmsPerTile', 'found1', 'found3', 'found5', 'foundAll', 'chance3', 'chanceAll', 'v0found', 'v0detected'}));
end

function mirrorJudge(S, grid, Sel, THR, resDir)
D = S.D;  R = S.R;  T = S.T;  U = S.U;  sp = S.sp;  nR = height(R);  sums = [0 37 -61];  rows = {};
for h = 1:nR
    o = Sel(h);  g = grid(o);  thr = THR(o, h, h);
    E0c = cell(1, 2);  E0c{g.band} = baseE0(S, h, g.band, []);  E0all = cell(nR, 2);  E0all{h, g.band} = E0c{g.band};
    P = struct('LocalWindow', g.lw, 'Smooth', 5, 'Persist', g.persist, 'Edge', 8);
    pa = struct('LocalWindow', g.lw, 'Smooth', 5, 'Persist', g.persist, 'MinSep', max(1, round(g.sep / sp)), 'Threshold', thr, 'MaxAlarms', Inf, 'Join', 5, 'Edge', 8);
    cnt = zeros(2, 3, 2);                                                        % [labelled/unlabelled, sum, confirmed/not]
    for p = 1:R.nP(h)
        Eb = double(D.blk{h}{p}(:, :, g.band));  if g.base, Eb = Eb ./ max(E0c{g.band}, 0.01 * median(E0c{g.band})); end
        Z = dasim.internal.alarmField(Eb, P);  A = dasim.internal.alarmsFromBlocks([], pa, Z);
        us = find(U.rec == h & U.piece == p).';  nch = R.nch(h);
        for a = 1:numel(A)
            C = A(a).channel;  b = A(a).block;  lab = 1;
            near = false;  for u = us, if nearDist(D.paths{U.path(u)}, C, R.wr(h), b, sp) <= 10, near = true; break, end, end
            lab = 2 - near;
            for si = 1:3
                Cp = R.S0(h) + sums(si) - C;  if Cp < 4 || Cp > nch - 3, continue, end
                zz = max(Z((Cp - 3):(Cp + 3), max(1, b - 1):min(size(Z, 2), b + 1)), [], 'all');
                cnt(lab, si, 1 + (zz >= 0.5 * thr)) = cnt(lab, si, 1 + (zz >= 0.5 * thr)) + 1;
            end
        end
    end
    for lab = 1:2, for si = 1:3, rows(end+1, :) = {h, char(extractBefore(R.name(h), "_20")), lab == 1, sums(si), cnt(lab, si, 1) + cnt(lab, si, 2), cnt(lab, si, 2)}; end, end %#ok<AGROW>
end
M = cell2table(rows, 'VariableNames', {'rec', 'recording', 'labelled', 'sumOffset', 'alarms', 'confirmed'});  M.recording = string(M.recording);
writetable(M, fullfile(resDir, 'multi_mirror_judge.csv'));
tot = groupsummary(M, {'labelled', 'sumOffset'}, 'sum', {'alarms', 'confirmed'});  tot.share = tot.sum_confirmed ./ tot.sum_alarms;  disp(tot);
end
