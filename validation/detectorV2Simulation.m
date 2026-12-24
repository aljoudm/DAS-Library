function R = detectorV2Simulation(opts)
%DETECTORV2SIMULATION  Simulated checks of the detector options (DETECTOR_V2_RULES.md, "Simulation checks", items 3 and 4).
%   3) events that fill the whole recording (custom 50 Hz sine, 30 nm; vehicle_static), 3 devices of the gate, 6 seeds, Duration 4 s, position 200 m, 400 m fibre:
%      per variant, the number of runs with the event score above the highest background score of the same variant and device, and within the device limit.
%   4) noisy channels (5 % of the channels, noise x10; [ASSUMED]), walking at 200 m, device 1, 12 seeds: the same counts, and the false-alarm scores.
arguments
    opts.Seeds (1,:) double = 1:6
    opts.Print (1,1) logical = true
    opts.WalkDuration (1,1) double = 2      % duration of the walking / noisy-channel runs [s]
    opts.SkipWholeWindow (1,1) logical = false
end
warning('off', 'dasim:device:wavelengthNotUpdated');  restore = onCleanup(@() warning('on', 'dasim:device:wavelengthNotUpdated'));
V = struct('name', {"v0", "A", "B", "AB"}, 'args', {{}, {'BlockSeconds', 0.5, 'Pool', "mean", 'Normalize', true}, {'BlockSeconds', 0.5, 'Pool', "max"}, {'BlockSeconds', 0.5, 'Pool', "max", 'Normalize', true}});
devs = {dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10, Resolution=5, ChannelSpacing=1, PeakPower=0.2), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=20, Wavelength=1310e-9, Attenuation=0.35)};
limit = [20 15 30];  dur = 4;  seeds = opts.Seeds;
rows = {};
% ---- 3) whole-window events
wholeEvents = ["sine50" "vehicle_static"];  if opts.SkipWholeWindow, wholeEvents = strings(1, 0); end
for evn = wholeEvents
    for d = 1:3
        sc = nan(numel(V), numel(seeds));  er = sc;  bg = sc;
        for s = 1:numel(seeds)
            rec0 = dasim.simulate(devs{d}, [], Duration=dur, Seed=seeds(s));  o0 = dasim.process(rec0);
            if evn == "sine50"
                t = (0:dasim.internal.numPulses(devs{d}, dur)-1) / devs{d}.PulseRate;
                ev = dasim.event("custom", Position=200, Width=10, Waveform=30e-9 * sin(2*pi*50*t));
            else, ev = dasim.event("vehicle_static", Position=200);
            end
            o1 = dasim.process(dasim.simulate(devs{d}, ev, Duration=dur, Seed=seeds(s)));
            for v = 1:numel(V)
                bg(v, s) = dasim.detect(o0, V(v).args{:}).score;
                h = dasim.detect(o1, V(v).args{:});  sc(v, s) = h.score;  er(v, s) = h.position - 200;
            end
        end
        for v = 1:numel(V)
            rows(end+1, :) = {"whole-window", evn, d, V(v).name, nnz(sc(v, :) > max(bg(v, :))), nnz(abs(er(v, :)) <= limit(d)), numel(seeds), median(sc(v, :)), max(bg(v, :))}; %#ok<AGROW>
        end
    end
end
% ---- 4) noisy channels
nc = struct('Fraction', 0.05, 'Boost', 10);  sd = 1:12;
sc = nan(numel(V), numel(sd));  er = sc;  bg = sc;  sc0 = sc;  er0 = sc;  bg0 = sc;
for s = 1:numel(sd)
    for noisy = [false true]
        if noisy, a = {'NoisyChannels', nc}; else, a = {}; end
        o0 = dasim.process(dasim.simulate(devs{1}, [], a{:}, Duration=opts.WalkDuration, Seed=sd(s)));
        o1 = dasim.process(dasim.simulate(devs{1}, dasim.event("walking", Position=200), a{:}, Duration=opts.WalkDuration, Seed=sd(s)));
        for v = 1:numel(V)
            h = dasim.detect(o1, V(v).args{:});  b = dasim.detect(o0, V(v).args{:}).score;
            if noisy, sc(v, s) = h.score;  er(v, s) = h.position - 200;  bg(v, s) = b;
            else, sc0(v, s) = h.score;  er0(v, s) = h.position - 200;  bg0(v, s) = b; end
        end
    end
end
for v = 1:numel(V)
    rows(end+1, :) = {sprintf("walking %gs, clean fibre", opts.WalkDuration), "walking", 1, V(v).name, nnz(sc0(v, :) > max(bg0(v, :))), nnz(abs(er0(v, :)) <= 20), numel(sd), median(sc0(v, :)), max(bg0(v, :))}; %#ok<AGROW>
    rows(end+1, :) = {sprintf("walking %gs, noisy channels", opts.WalkDuration), "walking", 1, V(v).name, nnz(sc(v, :) > max(bg(v, :))), nnz(abs(er(v, :)) <= 20), numel(sd), median(sc(v, :)), max(bg(v, :))}; %#ok<AGROW>
end
R = cell2table(rows, 'VariableNames', {'test','event','device','variant','scoreAboveMaxBackground','withinLimit','runs','medianEventScore','maxBackgroundScore'});
R.test = string(R.test);  R.event = string(R.event);  R.variant = string(R.variant);
if opts.Print, disp(R); end
end
