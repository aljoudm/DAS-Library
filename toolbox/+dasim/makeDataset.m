function info = makeDataset(dev, file, opts)
%DASIM.MAKEDATASET  Labelled windows of simulated DAS recordings (HDF5 + labels CSV).
%
%   info = dasim.makeDataset(dev, "out/set1.h5", WindowsPerClass=10, Seed=1)
%   D    = dasim.readDataset("out/set1.h5")
%
%   dev is the device of ONE WINDOW, e.g. dasim.device("generic", FiberLength=300, PulseRate=2000).
%   The window is dev.FiberLength long (300 m in full-das, [SIM SETTING]); Duration defaults to 2 s.
%
%   CLASSES (WindowsPerClass windows each, interleaved in the file)
%     walking running digging climbing vehicle animal   one event of that type
%     background   environmental noise only (dasim.event "background", 50 m wide)
%     rest         the fibre at rest: no event at all
%
%   WHAT VARIES FROM WINDOW TO WINDOW (all written to the labels CSV)
%     seed            a new random fibre and noise for every window (seed, +1, +2, +3 are used; windows
%                     are 10 apart): Seed + 10*(index-1)
%     position        uniform between Margin and FiberLength-Margin (default 40 m) [SIM SETTING]
%     coupling        log-normal, mean 1, sigma CouplingSigma (0.4)    [ASSUMED] full-das coupling_sigma, no source
%     StartDistance   uniform between 0 and MaxStartDistance (10 km)   [ASSUMED] lowers the power as on a long fibre
%   The values of one window come from their own stream (seed+3), so they do not depend on the order.
%
%   NATURAL VARIATION OF THE WAVEFORM (Variation=true, the default; false uses the fixed values of the original)
%     step interval (rate = 1/interval), ring frequency, decay time, sway frequency (climbing), vehicle speed and
%     engine frequency are drawn per window, uniformly, from ranges that overlap between similar classes
%     (dasim.internal.eventParams). All ranges are [ASSUMED], no source. The drawn values are columns of the CSV
%     (empty where a type does not have the parameter), drawn after position, coupling and StartDistance.
%
%   MOVING SOURCES (Moving=true, the default; false = every source stays at its position, as in version 0.1)
%     walking, running and vehicle move: speed_ms drawn uniformly from dasim.internal.speedRange ([MEASURED: Brno labels, dev recordings]),
%     direction (+1/-1) at random, both after the waveform parameters. position_m is the source position at the middle of the window;
%     the window may be left by a fast vehicle (no error). A moving vehicle is the broadband model (spectral_slope drawn, vehicle_speed_ms empty);
%     a vehicle with Moving=false is the old static model (vehicle_speed_ms drawn, spectral_slope empty). Animal, digging, climbing stay.
%
%   SPLIT: split = train / validation / test, per class, in the proportions Split (default [0.7 0.15 0.15],
%   at least one window each). Every window has its own seed, hence its own fibre: no fibre appears in two
%   splits. Change Seed for a new, independent dataset.
%
%   OUTPUT FILE (HDF5, written one window at a time)
%     /dL   single [window x time x channel] elongation in metres, low-passed and decimated to ~OutputRate
%     /t    time [s] (1 x time)     /z  channel positions [m] along the window (1 x channel)
%     MATLAB sees [channel x time x window] with h5read; dasim.readDataset reorders to window x time x channel.
%     h5py / numpy see (window, time, channel) directly.
%   labels CSV (same name, .csv): id, window, class, position_m, source_position_m, snr_db, coupling,
%     start_distance_m, seed, profile, split, step_interval_s, ring_hz, decay_s, sway_hz, vehicle_speed_ms, engine_hz,
%     spectral_slope, speed_ms (0 = stays), direction (+1/-1, empty where speed is 0)
%     position_m is the true intrusion position (empty for background and rest);
%     source_position_m is where the simulated source sits (also for background, empty for rest);
%     snr_db is the local backscatter-to-noise power at the source (at the window centre for rest),
%     including the loss over StartDistance.
%
%   LABELS COME FROM SIMULATED WAVEFORMS. Walking, digging and vehicle are model assumptions of
%   DAS-Simulation; running, climbing, animal and background are [ASSUMED] with no source (see dasim.event).
%
%   Options: WindowsPerClass (10), Duration (2 s), Seed (1), OutputRate (510 Hz [SIM SETTING] full-das
%   fs_win_hz; the real rate is PulseRate/round(PulseRate/OutputRate), 500 Hz at 2000 Hz), Margin, CouplingSigma,
%   MaxStartDistance, Split, Classes, Verbose.
%
%   Example
%     dev = dasim.device("generic", FiberLength=120, PulseRate=2000);
%     info = dasim.makeDataset(dev, fullfile(tempdir, "d.h5"), WindowsPerClass=3, Duration=1, Seed=1, Margin=30);
%
%   LIMITS. Windows are simulated: a classifier trained on them has not seen real recordings.
%
%   See also dasim.readDataset, dasim.simulate.

arguments
    dev (1,1) struct
    file (1,1) string
    opts.WindowsPerClass (1,1) double {mustBePositive, mustBeInteger} = 10
    opts.Duration double = []
    opts.Seed (1,1) double = 1
    opts.OutputRate (1,1) double {mustBePositive} = 510
    opts.Margin (1,1) double {mustBeNonnegative} = 40
    opts.CouplingSigma (1,1) double {mustBeNonnegative} = 0.4
    opts.MaxStartDistance (1,1) double {mustBeNonnegative} = 10e3
    opts.Variation (1,1) logical = true
    opts.Moving (1,1) logical = true
    opts.Split (1,3) double {mustBeNonnegative} = [0.7 0.15 0.15]
    opts.Classes (1,:) string = ["walking" "running" "digging" "climbing" "vehicle" "animal" "background" "rest"]
    opts.Verbose (1,1) logical = false
end
known = ["walking" "running" "digging" "climbing" "vehicle" "animal" "background" "rest"];
if ~all(ismember(opts.Classes, known)) || numel(unique(opts.Classes)) ~= numel(opts.Classes)
    error('dasim:makeDataset:badClass', 'Classes must be distinct names from: %s.', strjoin(known, ", "));
end
N = opts.WindowsPerClass;
if N < 3
    error('dasim:makeDataset:tooFewWindows', 'WindowsPerClass must be at least 3 (one window for each of train, validation, test).');
end
if abs(sum(opts.Split) - 1) > 1e-9
    error('dasim:makeDataset:badSplit', 'Split must add up to 1 but adds up to %g. Give three fractions such as Split=[0.7 0.15 0.15].', sum(opts.Split));
end
if isempty(opts.Duration), opts.Duration = dev.DefaultDuration; end
if dev.FiberLength < 2*opts.Margin + 10
    error('dasim:makeDataset:windowTooShort', 'FiberLength %.4g m is too short for a margin of %g m at both ends.', dev.FiberLength, opts.Margin);
end
dec = max(1, round(dev.PulseRate / opts.OutputRate));
fsOut = dev.PulseRate / dec;
dasim.internal.checkSeed(opts.Seed + 10*(numel(opts.Classes)*N) + 3);

% split of the N windows of a class by rank
nTest = max(1, round(opts.Split(3) * N));
nVal  = max(1, round(opts.Split(2) * N));
nTrain = N - nVal - nTest;
if nTrain < 1
    error('dasim:makeDataset:badSplit', 'Split leaves no training window for WindowsPerClass = %d.', N);
end
splitOfRank = [repmat("train", 1, nTrain), repmat("validation", 1, nVal), repmat("test", 1, nTest)];

nCls = numel(opts.Classes);
nW = nCls * N;
file = string(file);
[folder, name, ~] = fileparts(file);
if folder ~= "" && ~isfolder(folder), mkdir(folder); end
csvFile = fullfile(folder, name + ".csv");
if isfile(file), delete(file); end

pnames = ["StepInterval" "RingFrequency" "DecayTime" "SwayFrequency" "VehicleSpeed" "EngineFrequency" "SpectralSlope"];
pcols  = ["step_interval_s" "ring_hz" "decay_s" "sway_hz" "vehicle_speed_ms" "engine_hz" "spectral_slope"];
mcols  = ["speed_ms" "direction"];
labels = table('Size', [nW 20], ...
    'VariableTypes', ["string" "double" "string" repmat("double", 1, 6) "string" "string" repmat("double", 1, 9)], ...
    'VariableNames', ["id" "window" "class" "position_m" "source_position_m" "snr_db" "coupling" "start_distance_m" "seed" "profile" "split" pcols mcols]);
for c = [pcols mcols], labels.(c) = nan(nW, 1); end
t0 = tic;
created = false;
for w = 1:nW
    ci   = mod(w-1, nCls) + 1;                 % class, interleaved
    rank = floor((w-1) / nCls) + 1;            % window number inside the class
    cls  = opts.Classes(ci);
    seed = opts.Seed + 10*(w-1);
    sMeta = RandStream('mt19937ar', 'Seed', seed + 3);
    pos   = opts.Margin + (dev.FiberLength - 2*opts.Margin) * rand(sMeta);
    coup  = exp(opts.CouplingSigma * randn(sMeta) - opts.CouplingSigma^2/2);
    start = opts.MaxStartDistance * rand(sMeta);

    if cls == "rest"
        ev = [];  src = NaN;  zref = dev.FiberLength/2;  truePos = NaN;
    else
        sr = dasim.internal.speedRange(cls);
        moving = opts.Moving && ~isempty(sr);
        if cls == "vehicle" && ~moving, P = dasim.internal.eventParams("vehicle_static"); else, P = dasim.internal.eventParams(cls); end
        prm = P.Default;
        for pn = P.Names
            % the moving vehicle has no pass envelope (VehicleSpeed); the static vehicle has no spectral slope: no draw, empty label
            if cls == "vehicle" && ((moving && pn == "VehicleSpeed") || (~moving && pn == "SpectralSlope")), continue; end
            if opts.Variation
                r = P.Range.(pn);
                prm.(pn) = r(1) + (r(2) - r(1)) * rand(sMeta);
            end
            labels.(pcols(pnames == pn))(w) = prm.(pn);
        end
        if isempty(P.Names), prm = []; end
        spd = 0;  dirn = 1;
        if moving
            spd  = sr(1) + (sr(2) - sr(1)) * rand(sMeta);
            dirn = 2 * (rand(sMeta) > 0.5) - 1;
        end
        if cls ~= "background", labels.speed_ms(w) = spd; end
        if moving, labels.direction(w) = dirn; end
        ev = dasim.event(cls, Position=pos, Coupling=coup, Params=prm, Speed=spd, Direction=dirn);
        src = pos;  zref = pos;
        if cls == "background", truePos = NaN; else, truePos = pos; end
    end
    snr = 10*log10(dev.BackscatterPower0 * exp(-2*dev.AlphaPower*(zref + start)) / dev.NoisePower);

    rec = dasim.simulate(dev, ev, Duration=opts.Duration, Seed=seed, StartDistance=start);
    out = dasim.process(rec);
    X = dasim.internal.decimateFft(out.dL, out.fs, dec, 2);          % channel x time
    if ~created
        nCh = size(X, 1);  nT = size(X, 2);
        h5create(file, '/dL', [nCh nT nW], 'Datatype', 'single', 'ChunkSize', [nCh nT 1], 'Deflate', 3);
        h5create(file, '/t', [1 nT], 'Datatype', 'double');
        h5create(file, '/z', [1 nCh], 'Datatype', 'double');
        h5write(file, '/t', (0:nT-1) / fsOut);
        h5write(file, '/z', double(out.z(:)).');
        h5writeatt(file, '/dL', 'dimensions', 'window x time x channel (as seen from C/Python)');
        h5writeatt(file, '/dL', 'unit', 'm');
        h5writeatt(file, '/t', 'unit', 's');
        h5writeatt(file, '/z', 'unit', 'm');
        h5writeatt(file, '/', 'sample_rate_Hz', fsOut);
        h5writeatt(file, '/', 'toolbox_version', char(dasim.version()));
        h5writeatt(file, '/', 'options_json', jsonencode(rmfield(opts, intersect(fieldnames(opts), {'NoiseModel'}))));
        h5writeatt(file, '/', 'note', 'Simulated waveforms; several event waveforms are assumptions with no source. See labels CSV.');
        created = true;
    end
    h5write(file, '/dL', single(X), [1 1 w], [nCh nT 1]);

    labels.id(w) = sprintf("w%05d", w);
    labels.window(w) = w;
    labels.class(w) = cls;
    labels.position_m(w) = truePos;
    labels.source_position_m(w) = src;
    labels.snr_db(w) = snr;
    if isempty(ev), labels.coupling(w) = NaN; else, labels.coupling(w) = coup; end
    labels.start_distance_m(w) = start;
    labels.seed(w) = seed;
    labels.profile(w) = string(dev.Profile);
    labels.split(w) = splitOfRank(rank);
    if opts.Verbose && mod(w, max(1, round(nW/10))) == 0
        fprintf('dataset: %d/%d windows (%.0f s)\n', w, nW, toc(t0));
    end
end
writetable(labels, csvFile);

info.File = file;  info.Labels = csvFile;  info.NumWindows = nW;  info.fs = fsOut;
info.NumChannels = nCh;  info.NumSamples = nT;  info.Decimation = dec;  info.Table = labels;
if opts.Verbose
    fprintf('dataset: %d windows written to %s (%.0f s)\n', nW, file, toc(t0));
end
end
