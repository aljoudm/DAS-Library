function R = runGate(opts)
%RUNGATE  The Step 3 gate: 3 devices x 5 events x 12 seeds, 400 m fibre, event at 200 m.
%   R = runGate()                       gate as specified (StartDistance = 0)
%   R = runGate(StartDistance=10e3)     the same table for a window that starts 10 km along a longer fibre
%
%   Devices (resolution / gauge / position error limit):
%     1  generic, 10 m / 10 m / 20 m
%     2  channel spacing 1 m, peak power 0.2 W, 5 m / 10 m / 15 m
%     3  1310 nm, 0.35 dB/km, 10 m / 20 m / 30 m   (the wavelength warning is silenced here: the group
%        index and the backscatter coefficient are kept on purpose)
%     4  generic wavelength 1550 nm, 0.2 dB/km, 10 m / 20 m / 30 m (information only, not part of the gate)
%   Pulse rate 2000 Hz, Duration 2 s. Position error = detected position - 200 m (position correction on).
%   Background-only score: the same seeds without any event.
%   Devices=[3] runs only device 3. R.devices lists the device numbers of the first index.
%   R.err(device, event, seed), R.score(device, event, seed), R.bg(device, seed), R.limit, R.events.
arguments
    opts.StartDistance (1,1) double = 0
    opts.Seeds (1,:) double = 1:12
    opts.Duration (1,1) double = 2
    opts.Devices (1,:) double = 1:3
    opts.Print (1,1) logical = true
    opts.DetectArgs (1,:) cell = {}       % options of dasim.detect (default: none, the gate as before); used for both the events and the background
end
warning('off', 'dasim:device:wavelengthNotUpdated');
restore = onCleanup(@() warning('on', 'dasim:device:wavelengthNotUpdated'));

devsAll = {dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10, Resolution=5, ChannelSpacing=1, PeakPower=0.2), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=20, Wavelength=1310e-9, Attenuation=0.35), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=20, Resolution=10, Attenuation=0.2)};
limitAll = [20 15 30 30];
R.devices = opts.Devices;
devs = devsAll(opts.Devices);
R.limit = limitAll(opts.Devices);
R.events = ["walking" "running" "digging" "climbing" "vehicle"];
R.seeds  = opts.Seeds;
R.StartDistance = opts.StartDistance;
nD = numel(devs);  nE = numel(R.events);  nS = numel(opts.Seeds);
R.err = NaN(nD, nE, nS);  R.score = NaN(nD, nE, nS);  R.bg = NaN(nD, nS);

for d = 1:nD
    for s = 1:nS
        seed = opts.Seeds(s);
        rec = dasim.simulate(devs{d}, [], Duration=opts.Duration, Seed=seed, StartDistance=opts.StartDistance);
        R.bg(d, s) = dasim.detect(dasim.process(rec), opts.DetectArgs{:}).score;
        for e = 1:nE
            rec = dasim.simulate(devs{d}, dasim.event(R.events(e), Position=200), ...
                Duration=opts.Duration, Seed=seed, StartDistance=opts.StartDistance);
            hit = dasim.detect(dasim.process(rec), opts.DetectArgs{:});
            R.err(d, e, s) = hit.position - 200;
            R.score(d, e, s) = hit.score;
        end
    end
end

inLimit = abs(R.err) <= reshape(R.limit, [], 1);
R.withinFraction = nnz(inLimit) / numel(inLimit);
R.minScore = squeeze(min(R.score, [], 3));            % device x event
R.maxBg    = max(R.bg, [], 2);                        % device
R.scoresAboveBg = all(R.score > reshape(R.maxBg, [], 1, 1), 'all');

if opts.Print
    fprintf('\n   StartDistance = %g km, %d seeds, Duration %g s\n', opts.StartDistance/1e3, nS, opts.Duration);
    fprintf('   %-3s %-9s %-6s %-7s %-12s %-12s %-10s %-10s\n', 'dev', 'event', 'limit', 'within', 'mean err [m]', 'max |err| [m]', 'min score', 'max bg');
    for d = 1:nD
        for e = 1:nE
            x = squeeze(R.err(d, e, :));
            fprintf('   %-3d %-9s %-6g %-7s %-12.2f %-13.2f %-10.1f %-10.1f\n', R.devices(d), R.events(e), R.limit(d), ...
                sprintf('%d/%d', nnz(abs(x) <= R.limit(d)), nS), mean(x), max(abs(x)), R.minScore(d, e), R.maxBg(d));
        end
    end
    fprintf('   overall within limit: %d/%d = %.1f %%;  every event score above the highest background score: %d\n', ...
        nnz(inLimit), numel(inLimit), 100*R.withinFraction, R.scoresAboveBg);
end
end
