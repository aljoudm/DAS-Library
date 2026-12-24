function R = largeStudy(opts)
%LARGESTUDY  Large simulated study, rules in LARGE_STUDY_RULES.md (written before the run). Resumes from saved blocks.
%   R = largeStudy()                       full study (10 runs per case)
%   R = largeStudy(RunsPerCase=2, Calib=20, Test=20)    a small trial
%   Progress is saved per device/noise block in opts.WorkDir; delete the files there to restart.
arguments
    opts.RunsPerCase (1,1) double = 10
    opts.Calib (1,1) double = 200
    opts.Test (1,1) double = 200
    opts.WorkDir (1,1) string = fullfile(tempdir, 'large_study')
    opts.Strengths (1,:) double = [0.02 0.05 0.1 0.3 1]
    opts.Duration (1,1) double = 4
end
warning('off', 'dasim:device:wavelengthNotUpdated');  restore = onCleanup(@() warning('on', 'dasim:device:wavelengthNotUpdated'));
if ~isfolder(opts.WorkDir), mkdir(opts.WorkDir); end
devs = {dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10, Resolution=5, ChannelSpacing=1, PeakPower=0.2), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=20, Wavelength=1310e-9, Attenuation=0.35)};
limit = [20 15 30];
events = ["walking" "running" "digging" "climbing" "vehicle" "walking" "running" "vehicle"];
moving = [false false false false false true true true];
det = {{}, {'BlockSeconds', 0.5, 'Pool', "max"}};       % 1 default, 2 B (the robust threshold R is applied to its scores)
noisySpec = struct('Fraction', 0.05, 'Boost', 10);
nS = numel(opts.Strengths);  nE = numel(events);
tStart = tic;
for d = 1:3
    for noisy = [false true]
        f = fullfile(opts.WorkDir, sprintf('block_d%d_n%d.mat', d, noisy));
        if isfile(f), fprintf('largeStudy: block device %d noise %d already done\n', d, noisy); continue, end
        nargs = {};  if noisy, nargs = {'NoisyChannels', noisySpec}; end
        bgCal = zeros(opts.Calib, 2);  bgTest = zeros(opts.Test, 2);
        for i = 1:opts.Calib, bgCal(i, :) = bgScores(devs{d}, 5000000 + 10*(i + 1e4*(d-1) + 1e5*noisy), opts.Duration, det, nargs); end
        for i = 1:opts.Test,  bgTest(i, :) = bgScores(devs{d}, 9000000 + 10*(i + 1e4*(d-1) + 1e5*noisy), opts.Duration, det, nargs); end
        rows = cell(0, 13);  idx = 0;
        for e = 1:nE
            for s = 1:nS
                for k = 1:opts.RunsPerCase
                    idx = ((((d-1)*2 + noisy)*nE + (e-1))*nS + (s-1))*opts.RunsPerCase + k;      % unique run index
                    seed = 100000 + 10*idx;
                    rs = RandStream('mt19937ar', 'Seed', 777 + idx);
                    pos = 50 + 300 * rand(rs);
                    if moving(e)
                        sr = dasim.internal.speedRange(events(e));  spd = sr(1) + (sr(2) - sr(1)) * rand(rs);  dr = 2 * (rand(rs) > 0.5) - 1;
                        ev = dasim.event(events(e), Position=pos, Coupling=opts.Strengths(s), Speed=spd, Direction=dr);
                    else
                        spd = 0;  ev = dasim.event(events(e), Position=pos, Coupling=opts.Strengths(s));
                    end
                    try
                        rec = dasim.simulate(devs{d}, ev, nargs{:}, Duration=opts.Duration, Seed=seed);
                        o = dasim.process(rec);
                        for q = 1:2
                            h = dasim.detect(o, det{q}{:});  c = dasim.comparePath(h, rec.truth(1));
                            rows(end+1, :) = {idx, d, noisy, e, moving(e), opts.Strengths(s), k, seed, pos, spd, q, h.score, c.DistanceToPath}; %#ok<AGROW>
                        end
                    catch err
                        warning('largeStudy: run %d (seed %d) failed: %s', idx, seed, err.message);
                        for q = 1:2, rows(end+1, :) = {idx, d, noisy, e, moving(e), opts.Strengths(s), k, seed, pos, spd, q, NaN, NaN}; end %#ok<AGROW>
                    end
                end
            end
            fprintf('largeStudy: device %d noise %d event %d/%d done (%.0f s)\n', d, noisy, e, nE, toc(tStart));
        end
        ev = cell2table(rows, 'VariableNames', {'run','device','noisy','event','moving','strength','rep','seed','position','speed','detector','score','distToPath'});
        save(f, 'ev', 'bgCal', 'bgTest');
        fprintf('largeStudy: block device %d noise %d saved (%.0f s)\n', d, noisy, toc(tStart));
    end
end
R = collectBlocks(opts.WorkDir, events, limit);
end

function s = bgScores(dev, seed, dur, det, nargs)
o = dasim.process(dasim.simulate(dev, [], nargs{:}, Duration=dur, Seed=seed));
s = [dasim.detect(o, det{1}{:}).score, dasim.detect(o, det{2}{:}).score];
end

function R = collectBlocks(dir0, events, limit)
EV = table();  BG = table();
for d = 1:3
    for noisy = 0:1
        B = load(fullfile(dir0, sprintf('block_d%d_n%d.mat', d, noisy)));
        EV = [EV; B.ev]; %#ok<AGROW>
        for q = 1:2
            n = size(B.bgCal, 1);  sc = sort(B.bgCal(:, q));
            if q == 1, thr = sc(min(n, ceil((n + 1) * 0.95))); else, thr = dasim.internal.robustThreshold(B.bgCal(:, q), 0.05); end
            fa = sum(B.bgTest(:, q) > thr);  ci = dasim.internal.wilson(fa, size(B.bgTest, 1));
            BG = [BG; table(d, noisy, q, thr, n, size(B.bgTest, 1), fa, fa / size(B.bgTest, 1), ci(1), ci(2), 'VariableNames', {'device','noisy','detector','threshold','calibRuns','testRuns','falseAlarms','rate','lo','hi'})]; %#ok<AGROW>
        end
    end
end
EV = join(EV, BG(:, {'device','noisy','detector','threshold'}), 'Keys', {'device','noisy','detector'});
EV.eventName = events(EV.event).';
EV.limit = limit(EV.device).';
EV.detected = EV.score > EV.threshold;
EV.correct = EV.detected & EV.distToPath <= EV.limit;
EV.wrong = EV.detected & ~(EV.distToPath <= EV.limit);
R.runs = EV;  R.background = BG;
end
