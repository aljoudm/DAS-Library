function T = simEvidence(opts)
%SIMEVIDENCE  Part C: the ratio evidence with persistence (dasim.detect Evidence="ratio", Persist=5; FROZEN.md) against the classic scores in SIMULATION, on the same runs (condition 2 of
%   crossLineSim: assumed noisy channels, 8 s, site baseline from 3 quiet runs of the same simulated site). Threshold of every variant = 95 % quantile of its own calibration quiet runs; checked on
%   separate quiet runs. The two-copy option is not simulated (the simulator has no second copy).
arguments
    opts.Sites (1,1) double = 20
    opts.WorkDir (1,1) string = fullfile(tempdir, 'sim_evidence')
end
if ~isfolder(opts.WorkDir), mkdir(opts.WorkDir); end
f = fullfile(opts.WorkDir, 'runs.mat');
warning('off', 'dasim:device:wavelengthNotUpdated');  restore = onCleanup(@() warning('on', 'dasim:device:wavelengthNotUpdated'));
types = ["walking" "running" "vehicle" "sine"];  speeds = [1.5 3 10 0];
dev = dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10, Resolution=10, ChannelSpacing=2, PeakPower=0.1, Wavelength=1550e-9, Attenuation=0.2);
nargs = {'NoisyChannels', struct('Fraction', 0.05, 'Boost', 10)};
names = ["v0+Base" "B+Base" "ratio" "ratio+persist5" "ratio(2-200)+persist5"];
if isfile(f), L = load(f);  cal = L.cal;  chk = L.chk;  ev = L.ev;
else
    cal = nan(opts.Sites * 5, numel(names));  chk = cal;  ev = table();  t0 = tic;
    for s = 1:opts.Sites
        ss = 2600000000 + 10 * s;  q = cell(1, 3);
        for j = 1:3, q{j} = dasim.process(dasim.simulate(dev, [], nargs{:}, Duration=8, Seed=2700000000 + 10 * ((s - 1) * 3 + j), SiteSeed=ss)); end
        b8 = dasim.channelBaseline(q);  b2 = dasim.channelBaseline(q, Band=[2 200]);
        for j = 1:5
            cal((s-1)*5 + j, :) = run1(dev, [], nargs, 2800000000 + 10 * ((s - 1) * 5 + j), ss, b8, b2);
            chk((s-1)*5 + j, :) = run1(dev, [], nargs, 2900000000 + 10 * ((s - 1) * 5 + j), ss, b8, b2);
        end
        for j = 1:20
            seed = 3000000000 + 10 * ((s - 1) * 20 + j);  ti = ceil(j / 5);
            rs = RandStream('mt19937ar', 'Seed', seed + 3);
            st = exp(log(0.05) + (log(3) - log(0.05)) * rand(rs));  pos = 50 + 300 * rand(rs);  dr = 2 * (rand(rs) > 0.5) - 1;
            if speeds(ti) > 0, e = dasim.event(types(ti), Position=pos, Coupling=st, Speed=speeds(ti), Direction=dr);
            else, e = dasim.event(types(ti), Position=pos, Coupling=st); end
            [sc, dp] = run1(dev, e, nargs, seed, ss, b8, b2);
            ev = [ev; table(s, ti, st, sc, dp, 'VariableNames', {'site', 'type', 'strength', 'score', 'dist'})]; %#ok<AGROW>
        end
        fprintf('simEvidence: site %d/%d (%.0f s)\n', s, opts.Sites, toc(t0));
    end
    save(f, 'cal', 'chk', 'ev', 'names', 'types');
end
rows = {};
for v = 1:numel(names)
    c = cal(:, v);  c = sort(c(isfinite(c)));  thr = c(min(numel(c), ceil((numel(c) + 1) * 0.95)));
    fa = mean(chk(:, v) > thr);  sc = ev.score(:, v);  dp = ev.dist(:, v);
    for ti = [0 1:4]
        m = ev.type == ti;  if ti == 0, m = true(height(ev), 1); end
        n = sum(m);  d = sum(sc(m) > thr);  fd = sum(sc(m) > thr & dp(m) <= 10);
        ci = dasim.internal.wilson(fd, n);
        lab = "all";  if ti > 0, lab = types(ti); end
        rows(end+1, :) = {names(v), lab, n, d / n, fd / n, ci(1), ci(2), mean(dp(m) <= 10), fa}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'variant', 'type', 'events', 'detected', 'found', 'foundLo', 'foundHi', 'within10m', 'faOnCheckRuns'});  T.variant = string(T.variant);  T.type = string(T.type);
disp(T);  writetable(T, fullfile(fileparts(mfilename('fullpath')), 'results', 'sim_evidence.csv'));
end

function [sc, dp] = run1(dev, e, nargs, seed, ss, b8, b2)
rec = dasim.simulate(dev, e, nargs{:}, Duration=8, Seed=seed, SiteSeed=ss);  o = dasim.process(rec);
h = {dasim.detect(o, BlockSeconds=0.5, Pool="mean", Baseline=b8), dasim.detect(o, BlockSeconds=0.5, Pool="max", Baseline=b8), ...
     dasim.detect(o, BlockSeconds=0.5, Evidence="ratio", Baseline=b8), dasim.detect(o, BlockSeconds=0.5, Evidence="ratio", Persist=5, Baseline=b8), ...
     dasim.detect(o, BlockSeconds=0.5, Evidence="ratio", Persist=5, Band=[2 200], Baseline=b2)};
sc = cellfun(@(x) x.score, h);  dp = nan(1, numel(h));
if ~isempty(e), dp = cellfun(@(x) dasim.comparePath(x, rec.truth(1)).DistanceToPath, h); end
end
