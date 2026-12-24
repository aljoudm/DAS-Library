function cal = calibrate(dev, opts)
%DASIM.CALIBRATE  Detection threshold for a chosen false-alarm rate, from background-only recordings.
%
%   cal = dasim.calibrate(dev, FalseAlarmRate=0.01)
%   cal = dasim.calibrate(dev, FalseAlarmRate=0.01, NumRuns=300, Duration=2, StartDistance=10e3, SeedStart=100001)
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
%   cal.Threshold, cal.FalseAlarmRate, cal.NumRuns, cal.MinRuns, cal.RunsToVerify, cal.Scores,
%   cal.Seeds, cal.Duration, cal.StartDistance, cal.Detect (options used), cal.Profile.

arguments
    dev (1,1) struct
    opts.FalseAlarmRate (1,1) double = NaN
    opts.NumRuns double = []
    opts.Duration double = []
    opts.StartDistance (1,1) double = 0
    opts.SeedStart (1,1) double = 100001
    opts.Band (1,2) double {mustBePositive} = [8 200]
    opts.EdgeChannels (1,1) double {mustBeNonnegative, mustBeInteger} = 8
    opts.Smooth (1,1) double {mustBePositive, mustBeInteger} = 5
    opts.Verbose (1,1) logical = false
end
p = opts.FalseAlarmRate;
if isnan(p)
    error('dasim:calibrate:noTarget', 'Give the false-alarm target you accept, e.g. FalseAlarmRate=0.01 (probability per recording).');
end
if ~(p > 0 && p < 1)
    error('dasim:calibrate:badTarget', 'FalseAlarmRate must lie between 0 and 1 (got %g).', p);
end
minRuns = ceil(1/p) - 1;
N = opts.NumRuns;
if isempty(N), N = minRuns; end
if ~(isscalar(N) && isfinite(N) && N == fix(N) && N >= 1)
    error('dasim:calibrate:badRuns', 'NumRuns must be one positive integer.');
end
if N < minRuns
    error('dasim:calibrate:tooFewRuns', ...
        'FalseAlarmRate %g needs at least %d background runs (got %d): with fewer the threshold cannot be below the largest score.', ...
        p, minRuns, N);
end
if isempty(opts.Duration), opts.Duration = dev.DefaultDuration; end
dasim.internal.checkSeed(opts.SeedStart + N);

scores = zeros(N, 1);
seeds  = opts.SeedStart + (0:N-1)';
for i = 1:N
    rec = dasim.simulate(dev, [], Duration=opts.Duration, Seed=seeds(i), StartDistance=opts.StartDistance);
    hit = dasim.detect(dasim.process(rec), Band=opts.Band, EdgeChannels=opts.EdgeChannels, Smooth=opts.Smooth);
    scores(i) = hit.score;
    if opts.Verbose && mod(i, max(1, round(N/10))) == 0
        fprintf('calibrate: %d/%d runs\n', i, N);
    end
end
sorted = sort(scores);
k = ceil((N + 1) * (1 - p));

cal.Threshold       = sorted(k);
cal.FalseAlarmRate  = p;
cal.NumRuns         = N;
cal.MinRuns         = minRuns;
cal.RunsToVerify    = ceil(3/p);
cal.Scores          = scores;
cal.Seeds           = seeds;
cal.Duration        = opts.Duration;
cal.StartDistance   = opts.StartDistance;
cal.Detect          = struct('Band', opts.Band, 'EdgeChannels', opts.EdgeChannels, 'Smooth', opts.Smooth);
cal.Profile         = dev.Profile;
if opts.Verbose
    fprintf('calibrate: threshold %.2f for a false-alarm rate of %g per recording (%d runs, minimum %d; checking needs about %d)\n', ...
        cal.Threshold, p, N, minRuns, cal.RunsToVerify);
end
end
