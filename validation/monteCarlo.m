function R = monteCarlo(opts)
%MONTECARLO  Monte Carlo of about 10,000 event runs, rules in MONTE_CARLO_RULES.md (written before the run). Resumes from saved blocks.
%   R = monteCarlo(Device=1:3)                 runs the blocks (device x group) of the listed devices, saving each block in opts.WorkDir
%   R = monteCarlo(Trial=true)                 a tiny trial (also used to estimate the run time)
%   Run the three devices in three MATLAB processes at the same time: monteCarlo(Device=1), monteCarlo(Device=2), monteCarlo(Device=3).
%   Needs the window cache of detectorStudyV2 (tempdir/detector_v2_cache) for group 3 (noise model).
arguments
    opts.Device (1,:) double = 1:3
    opts.Group (1,:) double = 1:3
    opts.RunsPerGroup (1,1) double = 3334
    opts.Calib (1,1) double = 60
    opts.Test (1,1) double = 40
    opts.WorkDir (1,1) string = ""
    opts.CacheDir (1,1) string = fullfile(tempdir, 'detector_v2_cache')
    opts.Trial (1,1) logical = false
    opts.NoiseVersion (1,1) string {mustBeMember(opts.NoiseVersion, ["A" "D"])} = "A"   % group 3: A = old model (61 windows, no padding), D = padded, without hidden-activity windows (noiseModelD.m)
    opts.Duration (1,1) double = 4
end
if opts.WorkDir == "", opts.WorkDir = fullfile(tempdir, 'monte_carlo');  if opts.NoiseVersion == "D", opts.WorkDir = fullfile(tempdir, 'monte_carlo_D'); end, end
if opts.Trial, opts.RunsPerGroup = 12;  opts.Calib = 3;  opts.Test = 2;  opts.WorkDir = fullfile(tempdir, 'monte_carlo_trial'); end
warning('off', 'dasim:device:wavelengthNotUpdated');  restore = onCleanup(@() warning('on', 'dasim:device:wavelengthNotUpdated'));
if ~isfolder(opts.WorkDir), mkdir(opts.WorkDir); end
distGrid = 0:5:30;  nb = numel(distGrid);
limit = [20 15 30];
events = ["walking" "running" "digging" "climbing" "vehicle" "walking" "running" "vehicle"];
moving = [false false false false false true true true];
runs = buildRuns(opts.RunsPerGroup, events, moving);
nm = [];
tStart = tic;
for d = opts.Device
    for g = opts.Group
        f = fullfile(opts.WorkDir, sprintf('block_d%d_g%d.mat', d, g));
        if isfile(f), fprintf('monteCarlo: block device %d group %d already done\n', d, g); continue, end
        if g == 3 && isempty(nm)
            if opts.NoiseVersion == "D", nm = load(fullfile(tempdir, 'noise_model_D.mat')).nm; else, nm = quietModel(opts.CacheDir); end
        end
        dev = makeDevice(d, g);
        nargs = {};
        if g == 2, nargs = {'NoisyChannels', struct('Fraction', 0.05, 'Boost', 10)}; end
        if g == 3, nargs = {'NoiseModel', nm}; end
        bgCal = zeros(nb, opts.Calib, 2);  bgTest = zeros(nb, opts.Test, 2);
        for j = 1:nb
            for i = 1:opts.Calib, bgCal(j, i, :) = bgScores(dev, 500000000 + 10*(i + 1e3*(j-1) + 1e5*(d-1) + 1e6*(g-1)), distGrid(j)*1e3, opts.Duration, nargs); end
            for i = 1:opts.Test,  bgTest(j, i, :) = bgScores(dev, 700000000 + 10*(i + 1e3*(j-1) + 1e5*(d-1) + 1e6*(g-1)), distGrid(j)*1e3, opts.Duration, nargs); end
        end
        fprintf('monteCarlo: device %d group %d background done (%.0f s)\n', d, g, toc(tStart));
        mine = runs(runs.device == d & runs.group == g, :);
        out = nan(height(mine), 4);                       % default score, B score, distance to path of the default and of the B detection
        for k = 1:height(mine)
            r = mine(k, :);
            if r.moving
                ev = dasim.event(events(r.event), Position=r.position, Coupling=r.strength, Speed=r.speed, Direction=r.direction);
            else
                ev = dasim.event(events(r.event), Position=r.position, Coupling=r.strength);
            end
            try
                rec = dasim.simulate(dev, ev, nargs{:}, Duration=opts.Duration, Seed=r.seed, StartDistance=r.distance*1e3);
                o = dasim.process(rec);
                h1 = dasim.detect(o);  h2 = dasim.detect(o, BlockSeconds=0.5, Pool="max");
                c = dasim.comparePath(h1, rec.truth(1));  c2 = dasim.comparePath(h2, rec.truth(1));
                out(k, :) = [h1.score h2.score c.DistanceToPath c2.DistanceToPath];
            catch err
                warning('monteCarlo: run %d (seed %d) failed: %s', r.run, r.seed, err.message);
            end
            if mod(k, 100) == 0, fprintf('  block d%d g%d: %d/%d runs (%.0f s)\n', d, g, k, height(mine), toc(tStart)); end
        end
        mine.scoreDefault = out(:, 1);  mine.scoreB = out(:, 2);  mine.distDefault = out(:, 3);  mine.distB = out(:, 4);
        save(f, 'mine', 'bgCal', 'bgTest', 'distGrid');
        fprintf('monteCarlo: block device %d group %d saved (%.0f s)\n', d, g, toc(tStart));
    end
end
R = tStart;
end

function runs = buildRuns(nPer, events, moving)
% one row per run, deterministic: every random value from the run's own stream (master seed 2026)
n = 3 * nPer;  rows = cell(n, 12);
for i = 1:n
    rs = RandStream('mt19937ar', 'Seed', 2026 + i);
    g = ceil(i / nPer);
    d = randi(rs, 3);  e = randi(rs, numel(events));
    pos = 50 + 300 * rand(rs);  strength = exp(log(0.02) + (log(3) - log(0.02)) * rand(rs));  dist = 30 * rand(rs);
    spd = 0;  dr = 1;
    if moving(e), sr = dasim.internal.speedRange(events(e));  spd = sr(1) + (sr(2) - sr(1)) * rand(rs);  dr = 2 * (rand(rs) > 0.5) - 1; end
    rows(i, :) = {i, g, d, e, moving(e), pos, strength, dist, spd, dr, 300000000 + 10*i, 0};
end
runs = cell2table(rows(:, 1:11), 'VariableNames', {'run','group','device','event','moving','position','strength','distance','speed','direction','seed'});
end

function dev = makeDevice(d, g)
rate = 2000;  spacing = 2;  gauge = 10;  res = 10;  power = 0.1;  wl = 1550e-9;  att = 0.2;
switch d
    case 2, res = 5;  spacing = 1;  power = 0.2;
    case 3, gauge = 20;  wl = 1310e-9;  att = 0.35;
end
if g == 3, rate = 500;  spacing = 1.0209523; end         % matching the measured noise model (rate and spacing)
dev = dasim.device("generic", FiberLength=400, PulseRate=rate, GaugeLength=gauge, Resolution=res, ChannelSpacing=spacing, PeakPower=power, Wavelength=wl, Attenuation=att);
end

function nm = quietModel(cacheDir)
M = load(fullfile(cacheDir, 'M.mat')).M;  M = M(M.kind == "quiet" & M.role == "dev", :);      % dev only; locked recordings are never read
W = arrayfun(@(i) dasim.importRecording(double(load(M.file(i)).X), SamplingRate=500, ChannelSpacing=1.0209523), 1:height(M), 'UniformOutput', false);
nm = dasim.noiseFromRecording(W, Group=double(categorical(M.recording)).', EdgePad=false);
end

function s = bgScores(dev, seed, dist, dur, nargs)
o = dasim.process(dasim.simulate(dev, [], nargs{:}, Duration=dur, Seed=seed, StartDistance=dist));
s = [dasim.detect(o).score, dasim.detect(o, BlockSeconds=0.5, Pool="max").score];
end
