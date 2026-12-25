function baselineStudy(opts)
%BASELINESTUDY  Simulation study of dasim.channelBaseline / detect(Baseline=...); rules in BASELINE_RULES.md (written before the run).
%   baselineStudy(Device=1:3)      runs the cells (device x condition) of the listed devices, one saved block per cell (resumes)
%   baselineStudy(Trial=true)      two sites per cell only
%   Run the 3 devices in 3 MATLAB processes. Raw scores are saved; baselineStudyReport makes the tables.
arguments
    opts.Device (1,:) double = 1:3
    opts.Cond (1,:) double = 1:3
    opts.Sites (1,1) double = 40
    opts.WorkDir (1,1) string = ""
    opts.CacheDir (1,1) string = fullfile(tempdir, 'detector_v2_cache')
    opts.Trial (1,1) logical = false
    opts.NoiseVersion (1,1) string {mustBeMember(opts.NoiseVersion, ["A" "D"])} = "A"   % condition 3: A = old model, D = model version D (noiseModelD.m; Addendum 2 of MONTE_CARLO_RULES.md)
end
if opts.WorkDir == "", opts.WorkDir = fullfile(tempdir, 'baseline_study');  if opts.NoiseVersion == "D", opts.WorkDir = fullfile(tempdir, 'baseline_study_D'); end, end
if opts.Trial, opts.Sites = 2;  opts.WorkDir = fullfile(tempdir, 'baseline_study_trial'); end
if ~isfolder(opts.WorkDir), mkdir(opts.WorkDir); end
warning('off', 'dasim:device:wavelengthNotUpdated');  restore = onCleanup(@() warning('on', 'dasim:device:wavelengthNotUpdated'));
types = ["sine" "walking" "running" "digging" "climbing"];
detNames = ["v0" "A" "B" "AB" "v0+Base" "B+Base" "v0+BaseOld" "B+BaseOld"];
nm = [];  t0 = tic;
for d = opts.Device
    for g = opts.Cond
        f = fullfile(opts.WorkDir, sprintf('cell_d%d_g%d.mat', d, g));
        if isfile(f), fprintf('baselineStudy: cell d%d g%d done\n', d, g); continue, end
        if g == 3 && isempty(nm)
            if opts.NoiseVersion == "D", nm = load(fullfile(tempdir, 'noise_model_D.mat')).nm; else, nm = quietModel(opts.CacheDir); end
        end
        dev = makeDevice(d, g);
        nargs = {};  nargs0 = {};
        if g == 2, nargs = {'NoisyChannels', struct('Fraction', 0.05, 'Boost', 10)}; end
        if g == 3, nargs = {'NoiseModel', nm};  n0 = nm;  n0.Fractions(:) = 0;  nargs0 = {'NoiseModel', n0}; end
        cell_ = (d - 1) * 3 + (g - 1);
        bgCal = nan(opts.Sites * 4, 8);  bgChk = nan(opts.Sites * 4, 8);  ev = table();
        for s = 1:opts.Sites
            sid = cell_ * opts.Sites + s;                           % 1 .. 9*Sites
            ss = 1100000000 + 10 * sid;
            q = cell(1, 3);  recs = cell(1, 3);
            for j = 1:3
                recs{j} = dasim.simulate(dev, [], nargs{:}, Duration=4, Seed=1300000000 + 10 * ((sid - 1) * 3 + j), SiteSeed=ss);
                q{j} = dasim.process(recs{j});
            end
            base = dasim.channelBaseline(q);
            baseOld = base;
            if g >= 2
                pre = dasim.process(dasim.simulate(dev, [], nargs0{:}, Duration=4, Seed=1300000000 + 10 * (2000 + sid), SiteSeed=ss));
                bpre = dasim.channelBaseline(pre);
                nz = recs{1}.NoisyChannels;
                rs = RandStream('mt19937ar', 'Seed', ss + 7);
                half = nz(randperm(rs, numel(nz), floor(numel(nz) / 2)));
                Gs = dev.GaugeSamples;                                              % a raw noisy channel c is inside the gauge of the processed channels c-G .. c
                for c = half(:).', idx = max(1, c - Gs):min(numel(base.E0), c);  baseOld.E0(idx) = bpre.E0(idx); end
            end
            for j = 1:4
                bgCal((s-1)*4 + j, :) = scoresOf(dev, [], nargs, 1500000000 + 10 * ((sid - 1) * 4 + j), ss, base, baseOld, g);
                bgChk((s-1)*4 + j, :) = scoresOf(dev, [], nargs, 1700000000 + 10 * ((sid - 1) * 4 + j), ss, base, baseOld, g);
            end
            for j = 1:10
                seed = 1900000000 + 10 * ((sid - 1) * 10 + j);
                rs = RandStream('mt19937ar', 'Seed', seed + 3);                   % the run's own stream for the event values (stream Seed+3 is free in simulate)
                ti = randi(rs, numel(types));  pos = 50 + 300 * rand(rs);  st = exp(log(0.05) + (log(3) - log(0.05)) * rand(rs));
                e = dasim.event(types(ti), Position=pos, Coupling=st);
                [sc, ps] = scoresOf(dev, e, nargs, seed, ss, base, baseOld, g);
                ev = [ev; table(d, g, s, seed, ti, pos, st, sc, ps, 'VariableNames', {'device','cond','site','seed','type','position','strength','score','pos'})]; %#ok<AGROW>
            end
            fprintf('baselineStudy: d%d g%d site %d/%d (%.0f s)\n', d, g, s, opts.Sites, toc(t0));
        end
        save(f, 'bgCal', 'bgChk', 'ev', 'detNames', 'types');
    end
end
end

function [sc, ps] = scoresOf(dev, e, nargs, seed, ss, base, baseOld, g)
rec = dasim.simulate(dev, e, nargs{:}, Duration=4, Seed=seed, SiteSeed=ss);
o = dasim.process(rec);
h = {dasim.detect(o), dasim.detect(o, BlockSeconds=0.5, Pool="mean", Normalize=true), dasim.detect(o, BlockSeconds=0.5, Pool="max"), ...
     dasim.detect(o, BlockSeconds=0.5, Pool="max", Normalize=true), dasim.detect(o, Baseline=base), dasim.detect(o, BlockSeconds=0.5, Pool="max", Baseline=base)};
if g >= 2, h = [h, {dasim.detect(o, Baseline=baseOld), dasim.detect(o, BlockSeconds=0.5, Pool="max", Baseline=baseOld)}]; else, h = [h, {struct('score', NaN, 'position', NaN), struct('score', NaN, 'position', NaN)}]; end
sc = cellfun(@(x) x.score, h);  ps = cellfun(@(x) x.position, h);
end

function dev = makeDevice(d, g)
rate = 2000;  spacing = 2;  gauge = 10;  res = 10;  power = 0.1;  wl = 1550e-9;  att = 0.2;
switch d
    case 2, res = 5;  spacing = 1;  power = 0.2;
    case 3, gauge = 20;  wl = 1310e-9;  att = 0.35;
end
if g == 3, rate = 500;  spacing = 1.0209523; end
dev = dasim.device("generic", FiberLength=400, PulseRate=rate, GaugeLength=gauge, Resolution=res, ChannelSpacing=spacing, PeakPower=power, Wavelength=wl, Attenuation=att);
end

function nm = quietModel(cacheDir)
M = load(fullfile(cacheDir, 'M.mat')).M;  M = M(M.kind == "quiet" & M.role == "dev", :);
W = arrayfun(@(i) dasim.importRecording(double(load(M.file(i)).X), SamplingRate=500, ChannelSpacing=1.0209523), 1:height(M), 'UniformOutput', false);
nm = dasim.noiseFromRecording(W, Group=double(categorical(M.recording)).', EdgePad=false);
end
