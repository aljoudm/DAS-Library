function cal = calibrateThreshold(dev, opts)
%DASIM.CALIBRATETHRESHOLD  Detection threshold for a chosen false-alarm rate, from background-only recordings.
%
%   cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.01)
%   cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.01, NumRuns=300, Duration=2, StartDistance=10e3, SeedStart=100001)
%   hit = dasim.detect(out, Threshold=cal.Threshold)
%
%   Simulates NumRuns recordings WITHOUT any event (a new random fibre and noise for each, seeds
%   SeedStart, SeedStart+1, ...), computes the detection score of each, and returns the threshold:
%   the k-th smallest score with k = ceil((NumRuns+1)*(1-FalseAlarmRate)). For a new background-only
%   recording of the same kind, exchangeable with the calibration runs, the chance of a score above
%   this threshold is at most FalseAlarmRate (exactly 1/(NumRuns+1) when k = NumRuns).
%
%   FalseAlarmRate is the probability of a false alarm PER RECORDING of length Duration (not per hour).
%
%   HOW MANY RUNS
%     calibration:  NumRuns >= ceil(1/FalseAlarmRate) - 1 (0.1 -> 9, 0.01 -> 99, 0.001 -> 999).
%                   Fewer runs cannot resolve that rate: an error is raised. Default = that minimum.
%                   More runs make the threshold less noisy (it is an order statistic).
%     checking the claim on new seeds: about 3/FalseAlarmRate background runs with no alarm show,
%                   with 95 % confidence, that the true rate is below FalseAlarmRate (rule of three).
%
%   The threshold holds only for the same device, Duration, StartDistance and detect options (Band,
%   EdgeChannels, Smooth). A different fibre length, resolution, gauge or noise needs a new
%   calibration. Only "fibre at rest" is calibrated: environmental noise (e.g. the "background"
%   event) is not included.
%
%   Rule="robust" (default "quantile", the rule above): threshold = exp(m + z s) with m = median(ln scores), s = 1.4826 MAD(ln scores) and z the one-sided
%   normal point of 1-FalseAlarmRate (no score is removed). It has no exact guarantee; it is less moved by a few very large scores (validation/DETECTOR_V2_RULES.md).
%   BlockSeconds, Pool, Normalize are the options of dasim.detect and are used for the calibration scores.
%
%   REAL BACKGROUND: cal = dasim.calibrateThreshold([], Background={out1, out2, ...}, FalseAlarmRate=0.1) takes the scores from quiet recordings imported with
%   dasim.importRecording (cell array of outputs; same channels, sampling rate and length are your responsibility) instead of simulating them.
%   The same rules and the same minimum number of recordings apply. Nothing is simulated; Duration, StartDistance, SeedStart are ignored.
%   The threshold then holds for quiet recordings of that site and kind. Unlabelled activity inside them is part of the background.
%
%   cal.Threshold, cal.FalseAlarmRate, cal.NumRuns, cal.MinRuns, cal.RunsToVerify, cal.Scores,
%   cal.Seeds, cal.Duration, cal.StartDistance, cal.Detect (options used), cal.Profile.
%
%   Example
%     dev = dasim.device("generic", FiberLength=200, PulseRate=1000);
%     cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.1, NumRuns=30, Duration=1, Seed=1);  disp(cal.Threshold)
%
%   LIMITS. The threshold is only valid for the device, noise and duration used to make it, and for the detector settings used. With few runs it is an order statistic of few numbers (the help above gives the minimum number of runs).
%
%   See also dasim.detect, dasim.evaluate, dasim.checkQuiet.

arguments
    dev
    opts.FalseAlarmRate (1,1) double = NaN
    opts.NumRuns double = []
    opts.Duration double = []
    opts.StartDistance (1,1) double = 0
    opts.SeedStart (1,1) double = 100001
    opts.Band (1,2) double {mustBePositive} = [8 200]
    opts.EdgeChannels (1,1) double {mustBeNonnegative, mustBeInteger} = 8
    opts.Smooth (1,1) double {mustBePositive, mustBeInteger} = 5
    opts.BlockSeconds (1,1) double {mustBeNonnegative} = 0
    opts.Pool (1,1) string {mustBeMember(opts.Pool, ["max" "mean"])} = "max"
    opts.Normalize (1,1) logical = false
    opts.Rule (1,1) string {mustBeMember(opts.Rule, ["quantile" "robust"])} = "quantile"
    opts.Background cell = {}
    opts.Verbose (1,1) logical = false
end
useReal = ~isempty(opts.Background);
if ~useReal && ~(isstruct(dev) && isscalar(dev))
    error('dasim:calibrateThreshold:needDevice', 'Give a device from dasim.device, or [] together with Background={recordings}.');
end
p = opts.FalseAlarmRate;
if isnan(p)
    error('dasim:calibrateThreshold:noTarget', 'Give the false-alarm target you accept, e.g. FalseAlarmRate=0.01 (probability per recording).');
end
if ~(p > 0 && p < 1)
    error('dasim:calibrateThreshold:badTarget', 'FalseAlarmRate must lie between 0 and 1 (got %g).', p);
end
minRuns = ceil(1/p) - 1;
N = opts.NumRuns;
if isempty(N), N = minRuns; end
if ~(isscalar(N) && isfinite(N) && N == fix(N) && N >= 1)
    error('dasim:calibrateThreshold:badRuns', 'NumRuns must be one positive integer (for example NumRuns=100); it was %s.', mat2str(N));
end
if N < minRuns
    error('dasim:calibrateThreshold:tooFewRuns', ...
        'FalseAlarmRate %g needs at least %d background runs (got %d): with fewer the threshold cannot be below the largest score.', ...
        p, minRuns, N);
end
if useReal
    if numel(opts.Background) ~= N && isempty(opts.NumRuns), N = numel(opts.Background); end
    if numel(opts.Background) < N || N < minRuns
        error('dasim:calibrateThreshold:tooFewRuns', 'FalseAlarmRate %g needs at least %d background recordings (got %d).', p, minRuns, numel(opts.Background));
    end
    N = numel(opts.Background);
else
    if isempty(opts.Duration), opts.Duration = dev.DefaultDuration; end
    dasim.internal.checkSeed(opts.SeedStart + N);
end

scores = zeros(N, 1);
seeds  = opts.SeedStart + (0:N-1)';
if useReal, seeds = nan(N, 1); end
for i = 1:N
    if useReal
        o = opts.Background{i};
        if ~(isstruct(o) && all(isfield(o, {'dL', 'z', 'fs'})))
            error('dasim:calibrateThreshold:badBackground', 'Background{%d} is not a recording from dasim.importRecording or dasim.process.', i);
        end
    else
        rec = dasim.simulate(dev, [], Duration=opts.Duration, Seed=seeds(i), StartDistance=opts.StartDistance);
        o = dasim.process(rec);
    end
    hit = dasim.detect(o, Band=opts.Band, EdgeChannels=opts.EdgeChannels, Smooth=opts.Smooth, ...
        BlockSeconds=opts.BlockSeconds, Pool=opts.Pool, Normalize=opts.Normalize);
    scores(i) = hit.score;
    if opts.Verbose && mod(i, max(1, round(N/10))) == 0
        fprintf('calibrate: %d/%d runs\n', i, N);
    end
end
sorted = sort(scores);
k = ceil((N + 1) * (1 - p));

cal.Version         = dasim.version();      % version and all options are stored
cal.Options         = opts;
cal.Threshold       = sorted(k);
if opts.Rule == "robust", cal.Threshold = dasim.internal.robustThreshold(scores, p); end
cal.FalseAlarmRate  = p;
cal.NumRuns         = N;
cal.MinRuns         = minRuns;
cal.RunsToVerify    = ceil(3/p);
cal.Scores          = scores;
cal.Seeds           = seeds;
cal.Duration        = opts.Duration;
cal.StartDistance   = opts.StartDistance;
cal.Detect          = struct('Band', opts.Band, 'EdgeChannels', opts.EdgeChannels, 'Smooth', opts.Smooth, ...
                             'BlockSeconds', opts.BlockSeconds, 'Pool', opts.Pool, 'Normalize', opts.Normalize, 'Rule', opts.Rule);
cal.Profile         = "imported background";
if ~useReal, cal.Profile = dev.Profile; end
if opts.Verbose
    fprintf('calibrate: threshold %.2f for a false-alarm rate of %g per recording (%d runs, minimum %d; checking needs about %d)\n', ...
        cal.Threshold, p, N, minRuns, cal.RunsToVerify);
end
end
