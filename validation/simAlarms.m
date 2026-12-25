function T = simAlarms(opts)
%SIMALARMS  Part 3 step 7: the simulation must not get worse. dasim.detect(Alarms=true) against the single-answer detectors in simulation, 20 sites x 20 single events and 20 sites x 20 runs with TWO events
%   at least 100 m apart (rules: MULTI_ALARM_RULES.md). Condition of simEvidence (assumed noisy channels, 8 s, site baseline from 3 quiet runs). Threshold of the alarm list: the ceil((n+1)*0.95)-th smallest strongest-alarm
%   score of 5 calibration quiet runs per site (100 over all sites); checked on 100 separate quiet runs. Found = an alarm within 10 m of the path of the event (time not used: the simulator has no per-block truth here).
%   Alarm options are fixed in advance (no tuning): LocalWindow 100 m, MinSeparation 20 m, Persist 1, band [8 200], Baseline.
arguments
    opts.Sites (1,1) double = 20
    opts.WorkDir (1,1) string = fullfile(tempdir, 'sim_alarms')
end
if ~isfolder(opts.WorkDir), mkdir(opts.WorkDir); end
f = fullfile(opts.WorkDir, 'runs.mat');
warning('off', 'dasim:device:wavelengthNotUpdated');  restore = onCleanup(@() warning('on', 'dasim:device:wavelengthNotUpdated'));
types = ["walking" "running" "vehicle" "sine"];  speeds = [1.5 3 10 0];
dev = dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10, Resolution=10, ChannelSpacing=2, PeakPower=0.1, Wavelength=1550e-9, Attenuation=0.2);
nargs = {'NoisyChannels', struct('Fraction', 0.05, 'Boost', 10)};
if isfile(f), L = load(f);  cal = L.cal;  chk = L.chk;  ev = L.ev;
else
    cal = nan(opts.Sites * 5, 3);  chk = cal;  ev = table();  t0 = tic;
    for s = 1:opts.Sites
        ss = 3200000000 + 10 * s;  q = cell(1, 3);
        for j = 1:3, q{j} = dasim.process(dasim.simulate(dev, [], nargs{:}, Duration=8, Seed=3300000000 + 10 * ((s - 1) * 3 + j), SiteSeed=ss)); end
        b8 = dasim.channelBaseline(q);
        for j = 1:5
            cal((s-1)*5 + j, :) = quiet1(dev, nargs, 3400000000 + 10 * ((s - 1) * 5 + j), ss, b8);
            chk((s-1)*5 + j, :) = quiet1(dev, nargs, 3500000000 + 10 * ((s - 1) * 5 + j), ss, b8);
        end
        for j = 1:40
            seed = 3600000000 + 10 * ((s - 1) * 40 + j);  two = j > 20;  k = mod(j - 1, 20) + 1;  ti = ceil(k / 5);
            rs = RandStream('mt19937ar', 'Seed', seed + 3);
            st = exp(log(0.05) + (log(3) - log(0.05)) * rand(rs));  dr = 2 * (rand(rs) > 0.5) - 1;
            if ~two, pos = 50 + 300 * rand(rs); else, pos = 50 + 130 * rand(rs); end
            es = mkEvent(types(ti), speeds(ti), pos, st, dr);
            if two
                t2 = randi(rs, 4);  st2 = exp(log(0.05) + (log(3) - log(0.05)) * rand(rs));  p2 = 220 + 130 * rand(rs);  d2 = 2 * (rand(rs) > 0.5) - 1;
                es = [es, mkEvent(types(t2), speeds(t2), p2, st2, d2)]; %#ok<AGROW>
            end
            rec = dasim.simulate(dev, es, nargs{:}, Duration=8, Seed=seed, SiteSeed=ss);  o = dasim.process(rec);
            r = scoreEvents(o, rec, b8);
            ev = [ev; table(s, two, ti, st, r.score(1), r.score(2), r.found1(1), r.found1(2), 'VariableNames', {'site', 'two', 'type', 'strength', 'scoreV0', 'scoreB', 'foundV0', 'foundB'})]; %#ok<AGROW>
        end
        fprintf('simAlarms: site %d/%d (%.0f s)\n', s, opts.Sites, toc(t0));
    end
    save(f, 'cal', 'chk', 'ev');
end
% thresholds from the calibration quiet runs: columns = [v0+Base, B+Base, strongest alarm (Z)]
thr = zeros(1, 3);  fa = zeros(1, 3);
for v = 1:3, c = sort(cal(:, v));  thr(v) = c(min(numel(c), ceil((numel(c) + 1) * 0.95)));  fa(v) = mean(chk(:, v) > thr(v)); end
T = table();
for two = [false true]
    m = ev.two == two;  e = ev(m, :);  n = height(e);
    fv0 = e.scoreV0 > thr(1) & e.foundV0 == 1;  fb = e.scoreB > thr(2) & e.foundB == 1;
    fprintf('two=%d: %d runs\n', two, n);
    T = [T; row("v0+Base (one answer)", two, fv0, e, thr(1), fa(1))];  T = [T; row("B+Base (one answer)", two, fb, e, thr(2), fa(2))]; %#ok<AGROW>
end
writetable(T, fullfile(fileparts(mfilename('fullpath')), 'results', 'sim_alarms_basic.csv'));  disp(T);
% alarm lists need the threshold in the detect call: second pass over the saved scenario seeds
T2 = alarmPass(opts, thr(3), dev, nargs, types, speeds);  disp(T2);
end

function e = mkEvent(type, speed, pos, st, dr)
if speed > 0, e = dasim.event(type, Position=pos, Coupling=st, Speed=speed, Direction=dr); else, e = dasim.event(type, Position=pos, Coupling=st); end
end

function s = quiet1(dev, nargs, seed, ss, b8)
o = dasim.process(dasim.simulate(dev, [], nargs{:}, Duration=8, Seed=seed, SiteSeed=ss));
h1 = dasim.detect(o, BlockSeconds=0.5, Pool="mean", Baseline=b8);  h2 = dasim.detect(o, BlockSeconds=0.5, Pool="max", Baseline=b8);
a = dasim.detect(o, BlockSeconds=0.5, Alarms=true, MaxAlarms=1, LocalWindow=100, MinSeparation=20, Baseline=b8);
s = [h1.score h2.score a(1).score];
end

function r = scoreEvents(o, rec, b8)
% single-answer detectors: score and distance of their one position to each event (found = within 10 m of the NEAREST event); first alarm and chance are filled in the second pass
h1 = dasim.detect(o, BlockSeconds=0.5, Pool="mean", Baseline=b8);  h2 = dasim.detect(o, BlockSeconds=0.5, Pool="max", Baseline=b8);
d1 = min(arrayfun(@(t) dasim.comparePath(h1, t).DistanceToPath, rec.truth));  d2 = min(arrayfun(@(t) dasim.comparePath(h2, t).DistanceToPath, rec.truth));
r = struct('score', [h1.score h2.score], 'found1', [d1 <= 10, d2 <= 10]);
end

function t = row(name, two, found, e, thr, fa)
n = height(e);  ci = dasim.internal.wilson(sum(found), n);
t = table(string(name), two, n, thr, mean(found), ci(1), ci(2), fa, 'VariableNames', {'detector', 'twoEvents', 'runs', 'threshold', 'foundRun', 'lo', 'hi', 'faOnCheck'});
end

function T = alarmPass(opts, thrZ, dev, nargs, types, speeds)
% alarm lists on the same scenarios (same seeds), threshold thrZ; found per event; alarms per run; chance for the number of alarms
rows = {};  t0 = tic;
for s = 1:opts.Sites
    ss = 3200000000 + 10 * s;  q = cell(1, 3);
    for j = 1:3, q{j} = dasim.process(dasim.simulate(dev, [], nargs{:}, Duration=8, Seed=3300000000 + 10 * ((s - 1) * 3 + j), SiteSeed=ss)); end
    b8 = dasim.channelBaseline(q);
    for j = 1:40
        seed = 3600000000 + 10 * ((s - 1) * 40 + j);  two = j > 20;  k = mod(j - 1, 20) + 1;  ti = ceil(k / 5);
        rs = RandStream('mt19937ar', 'Seed', seed + 3);
        st = exp(log(0.05) + (log(3) - log(0.05)) * rand(rs));  dr = 2 * (rand(rs) > 0.5) - 1;
        if ~two, pos = 50 + 300 * rand(rs); else, pos = 50 + 130 * rand(rs); end
        es = mkEvent(types(ti), speeds(ti), pos, st, dr);
        if two
            t2 = randi(rs, 4);  st2 = exp(log(0.05) + (log(3) - log(0.05)) * rand(rs));  p2 = 220 + 130 * rand(rs);  d2 = 2 * (rand(rs) > 0.5) - 1;
            es = [es, mkEvent(types(t2), speeds(t2), p2, st2, d2)]; %#ok<AGROW>
        end
        rec = dasim.simulate(dev, es, nargs{:}, Duration=8, Seed=seed, SiteSeed=ss);  o = dasim.process(rec);
        A = dasim.detect(o, BlockSeconds=0.5, Alarms=true, LocalWindow=100, MinSeparation=20, Baseline=b8, Threshold=thrZ);
        na = numel(A);  nev = numel(rec.truth);  fo = false(1, nev);  fo3 = fo;  fo5 = fo;  p = zeros(1, nev);
        for e = 1:nev
            if na > 0
                d = arrayfun(@(a) dasim.comparePath(struct('position', a.position), rec.truth(e)).DistanceToPath, A);
                fo(e) = any(d <= 10);  fo3(e) = any(d(1:min(3, na)) <= 10);  fo5(e) = any(d(1:min(5, na)) <= 10);
            end
            span = max(abs(diff(rec.truth(e).Path(:)))) ;  if isempty(span) || ~isfinite(span), span = 0; end
            p(e) = min(1, (span + 20) / (400 - 32));
        end
        rows(end+1, :) = {s, two, nev, na, mean(fo), mean(fo3), mean(fo5), all(fo), mean(1 - (1 - p).^na), mean(1 - (1 - p).^min(na, 3))}; %#ok<AGROW>
    end
    fprintf('simAlarms pass 2: site %d/%d (%.0f s)\n', s, opts.Sites, toc(t0));
end
A = cell2table(rows, 'VariableNames', {'site', 'two', 'events', 'alarms', 'foundAll', 'found3', 'found5', 'allEventsFound', 'chanceAll', 'chance3'});
T = table();
for two = [false true]
    m = A.two == two;  n = sum(m);  nev = sum(A.events(m));
    kA = sum(A.foundAll(m) .* A.events(m));  ci = dasim.internal.wilson(round(kA), nev);
    k3 = sum(A.found3(m) .* A.events(m));  ci3 = dasim.internal.wilson(round(k3), nev);
    T = [T; table(two, n, mean(A.alarms(m)), kA / nev, ci(1), ci(2), k3 / nev, ci3(1), ci3(2), sum(A.foundAll(m) .* A.events(m) .* A.events(m)) / 1, mean(A.allEventsFound(m)), mean(A.chanceAll(m)), mean(A.chance3(m)), ...
        'VariableNames', {'twoEvents', 'runs', 'alarmsPerRun', 'foundEventAll', 'lo', 'hi', 'foundEvent3', 'lo3', 'hi3', 'unused', 'allEventsFoundShare', 'chanceAll', 'chance3'})]; %#ok<AGROW>
end
T.unused = [];
writetable(T, fullfile(fileparts(mfilename('fullpath')), 'results', 'sim_alarms_list.csv'));
end
