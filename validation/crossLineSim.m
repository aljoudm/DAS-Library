function crossLineSim(opts)
%CROSSLINESIM  Part 4 of CROSS_BASELINE_RULES.md in simulation: line-following score against B+Base on the same runs.
%   crossLineSim(Cond=2:3)   conditions: 2 = assumed noisy channels, 3 = measured noise model. One saved block per condition (resumes). Trial=true: 2 sites.
arguments
    opts.Cond (1,:) double = 2:3
    opts.Sites (1,1) double = 40
    opts.WorkDir (1,1) string = fullfile(tempdir, 'cross_line_sim')
    opts.CacheDir (1,1) string = fullfile(tempdir, 'detector_v2_cache')
    opts.Trial (1,1) logical = false
end
if opts.Trial, opts.Sites = 2;  opts.WorkDir = fullfile(tempdir, 'cross_line_sim_trial'); end
if ~isfolder(opts.WorkDir), mkdir(opts.WorkDir); end
warning('off', 'dasim:device:wavelengthNotUpdated');  restore = onCleanup(@() warning('on', 'dasim:device:wavelengthNotUpdated'));
types = ["walking" "running" "vehicle" "sine"];  speeds = [1.5 3 10 0];
nm = [];  t0 = tic;
for g = opts.Cond
    f = fullfile(opts.WorkDir, sprintf('cell_g%d.mat', g));
    if isfile(f), fprintf('crossLineSim: cond %d done\n', g); continue, end
    if g == 3 && isempty(nm), nm = quietModel(opts.CacheDir); end
    dev = makeDevice(g);
    nargs = {};
    if g == 2, nargs = {'NoisyChannels', struct('Fraction', 0.05, 'Boost', 10)}; end
    if g == 3, nargs = {'NoiseModel', nm}; end
    bgCal = nan(opts.Sites * 5, 2);  bgChk = nan(opts.Sites * 5, 2);  ev = table();
    for s = 1:opts.Sites
        sid = (g - 2) * opts.Sites + s;
        ss = 2100000000 + 10 * sid;
        q = cell(1, 3);
        for j = 1:3
            q{j} = dasim.process(dasim.simulate(dev, [], nargs{:}, Duration=8, Seed=2200000000 + 10 * ((sid - 1) * 3 + j), SiteSeed=ss));
        end
        base = dasim.channelBaseline(q);
        for j = 1:5
            bgCal((s-1)*5 + j, :) = scores(dev, [], nargs, 2300000000 + 10 * ((sid - 1) * 5 + j), ss, base);
            bgChk((s-1)*5 + j, :) = scores(dev, [], nargs, 2400000000 + 10 * ((sid - 1) * 5 + j), ss, base);
        end
        for j = 1:20
            seed = 2500000000 + 10 * ((sid - 1) * 20 + j);
            ti = ceil(j / 5);
            rs = RandStream('mt19937ar', 'Seed', seed + 3);
            st = exp(log(0.05) + (log(3) - log(0.05)) * rand(rs));  pos = 50 + 300 * rand(rs);  dr = 2 * (rand(rs) > 0.5) - 1;
            if speeds(ti) > 0, e = dasim.event(types(ti), Position=pos, Coupling=st, Speed=speeds(ti), Direction=dr);
            else, e = dasim.event(types(ti), Position=pos, Coupling=st); end
            [sc, ps, dp] = scores(dev, e, nargs, seed, ss, base);
            ev = [ev; table(g, s, seed, ti, pos, st, sc(1), sc(2), ps(1), ps(2), dp(1), dp(2), 'VariableNames', {'cond','site','seed','type','position','strength','scoreB','scoreLine','posB','posLine','distB','distLine'})]; %#ok<AGROW>
        end
        fprintf('crossLineSim: cond %d site %d/%d (%.0f s)\n', g, s, opts.Sites, toc(t0));
    end
    save(f, 'bgCal', 'bgChk', 'ev', 'types');
end
end

function [sc, ps, dp] = scores(dev, e, nargs, seed, ss, base)
rec = dasim.simulate(dev, e, nargs{:}, Duration=8, Seed=seed, SiteSeed=ss);
o = dasim.process(rec);
h = dasim.detect(o, BlockSeconds=0.5, Pool="max", Baseline=base);
[sl, pl] = lineScore(o, base);
sc = [h.score sl];  ps = [h.position pl];  dp = [NaN NaN];
if ~isempty(e)
    dp = [dasim.comparePath(h, rec.truth(1)).DistanceToPath, dasim.comparePath(struct('position', pl), rec.truth(1)).DistanceToPath];
end
end

function dev = makeDevice(g)
rate = 2000;  spacing = 2;  gauge = 10;  res = 10;  power = 0.1;  wl = 1550e-9;  att = 0.2;
if g == 3, rate = 500;  spacing = 1.0209523; end
dev = dasim.device("generic", FiberLength=400, PulseRate=rate, GaugeLength=gauge, Resolution=res, ChannelSpacing=spacing, PeakPower=power, Wavelength=wl, Attenuation=att);
end

function nm = quietModel(cacheDir)
M = load(fullfile(cacheDir, 'M.mat')).M;  M = M(M.kind == "quiet" & M.role == "dev", :);
W = arrayfun(@(i) dasim.importRecording(double(load(M.file(i)).X), SamplingRate=500, ChannelSpacing=1.0209523), 1:height(M), 'UniformOutput', false);
nm = dasim.noiseFromRecording(W, Group=double(categorical(M.recording)).', EdgePad=false);
end
