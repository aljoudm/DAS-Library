function tests = test_detect_options
%TEST_DETECT_OPTIONS  Options for real recordings (blocks, per-channel normalisation, robust threshold, noisy channels): off by default.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function out = noiseOut(loudChannels, burstChannel)
% 100 channels, 500 Hz, 8 s: white noise 1 nm; loud channels = noise 10 times larger all the time; burst = a 40 Hz sine of 0.5 s on one channel
rs = RandStream('mt19937ar', 'Seed', 5);
fs = 500;  N = 4000;  nCh = 100;  t = (0:N-1)/fs;
dL = 1e-9 * randn(rs, nCh, N);
dL(loudChannels, :) = 10 * dL(loudChannels, :);
if ~isempty(burstChannel)
    k = (t >= 3 & t < 3.5);  dL(burstChannel, k) = dL(burstChannel, k) + 15e-9 * sin(2*pi*40*t(k));
end
out = struct('dL', dL, 'z', (0:nCh-1)*1.0, 't', t, 'fs', fs);
end

function testDefaultsAreTheOldResult(tc)
out = noiseOut(30, 70);
a = dasim.detect(out);  b = dasim.detect(out, BlockSeconds=0, Pool="mean", Normalize=false);
verifyEqual(tc, [a.score a.position a.channel], [b.score b.position b.channel]);
verifyFalse(tc, isfield(a, 'Block'));
end

function testLoudChannelWinsUntilNormalised(tc)
out = noiseOut(30, 70);
base = dasim.detect(out);
verifyTrue(tc, abs(base.channel - 30) <= 2);                                  % the always-loud channel wins in the baseline
nrm = dasim.detect(out, BlockSeconds=0.5, Normalize=true, Pool="max");
verifyTrue(tc, abs(nrm.channel - 70) <= 2);                         % normalised, blocks: the burst wins
blk = dasim.detect(out, BlockSeconds=0.5, Pool="max");
verifyEqual(tc, blk.Block, 7);                                      % the burst 3.0-3.5 s is block 7 of 0.5 s (blocks 1..16 of 8 s)
end

function testNormalizeCanHideAWholeWindowEvent(tc)
% documented caution: an event that fills the whole recording is its own background
rs = RandStream('mt19937ar', 'Seed', 6);
fs = 500;  N = 4000;  t = (0:N-1)/fs;
dL = 1e-9 * randn(rs, 100, N);  dL(60, :) = dL(60, :) + 15e-9 * sin(2*pi*40*t);
out = struct('dL', dL, 'z', 0:99, 't', t, 'fs', fs);
verifyTrue(tc, abs(dasim.detect(out).channel - 60) <= 2);
n = dasim.detect(out, BlockSeconds=0.5, Pool="mean", Normalize=true);
verifyLessThan(tc, n.score, 3);                                    % hidden: score of a recording without event
end

function testNormalizeNeedsBlocks(tc)
verifyError(tc, @() dasim.detect(noiseOut(30, []), Normalize=true), 'dasim:detect:normalizeNeedsBlocks');
end

function testRobustThreshold(tc)
s = exp(randn(RandStream('mt19937ar', 'Seed', 1), 500, 1));        % log-normal(0,1): the 95 % point is exp(1.645)
t = dasim.internal.robustThreshold(s, 0.05);
verifyEqual(tc, t, exp(1.645), 'RelTol', 0.25);
s2 = [s; 1e6];                                                     % one huge score changes it by little (the 95 % quantile rule would not be robust)
verifyEqual(tc, dasim.internal.robustThreshold(s2, 0.05), t, 'RelTol', 0.02);
verifyError(tc, @() dasim.internal.robustThreshold([1 0 2], 0.05), 'dasim:internal:badScores');
end

function testNoisyChannelsOption(tc)
dev = dasim.device("generic", FiberLength=100, PulseRate=1000);
a = dasim.simulate(dev, [], Duration=0.2, Seed=4);
b = dasim.simulate(dev, [], Duration=0.2, Seed=4, NoisyChannels=[]);
verifyEqual(tc, a.field, b.field);                                  % off: identical
verifyEmpty(tc, a.NoisyChannels);
c = dasim.simulate(dev, [], Duration=0.2, Seed=4, NoisyChannels=struct('Fraction', 0.1, 'Boost', 10));
verifyEqual(tc, numel(c.NoisyChannels), round(0.1 * dev.NumChannels));
d = dasim.simulate(dev, [], Duration=0.2, Seed=4, NoisyChannels=struct('Fraction', 0.1, 'Boost', 10));
verifyEqual(tc, c.field, d.field);                                  % same seed, same channels
verifyEqual(tc, c.NoisyChannels, d.NoisyChannels);
x = abs(double(c.field - a.field));                                 % difference = extra noise only on the noisy channels
extra = mean(x, 2);  isN = false(dev.NumChannels, 1);  isN(c.NoisyChannels) = true;
verifyGreaterThan(tc, mean(extra(isN)), 3 * mean(extra(~isN)) + eps);
verifyError(tc, @() dasim.simulate(dev, [], NoisyChannels=struct('Fraction', 2, 'Boost', 3)), 'dasim:simulate:badNoisyChannels');
end

function testCalibrateRobust(tc)
dev = dasim.device("generic", FiberLength=100, PulseRate=1000);
c1 = dasim.calibrateThreshold(dev, FalseAlarmRate=0.2, Duration=0.5);
c2 = dasim.calibrateThreshold(dev, FalseAlarmRate=0.2, Duration=0.5, Rule="robust");
verifyEqual(tc, c1.Scores, c2.Scores);
verifyEqual(tc, c2.Threshold, dasim.internal.robustThreshold(c2.Scores, 0.2));
c3 = dasim.calibrateThreshold(dev, FalseAlarmRate=0.2, Duration=0.5, BlockSeconds=0.1, Pool="max", Normalize=true);
verifyEqual(tc, c3.Detect.BlockSeconds, 0.1);
verifyNotEqual(tc, c3.Scores, c1.Scores);
end

function testNoisyChannelsStreamAndSeedLimit(tc)
% the noisy channels use their own stream Seed+4 (Seed+3 belongs to the dataset metadata); the largest valid seed leaves room for it and for Seed+5 (noise model)
dev = dasim.device("generic", FiberLength=100, PulseRate=1000);
nc = struct('Fraction', 0.1, 'Boost', 10);
a = dasim.simulate(dev, [], Duration=0.1, Seed=10, NoisyChannels=nc);
s = RandStream('mt19937ar', 'Seed', 14);
verifyEqual(tc, a.NoisyChannels, sort(randperm(s, dev.NumChannels, round(0.1 * dev.NumChannels))));
dasim.simulate(dev, [], Duration=0.1, Seed=2^32 - 6, NoisyChannels=nc);                 % must not error
verifyError(tc, @() dasim.simulate(dev, [], Duration=0.1, Seed=2^32 - 5), 'dasim:simulate:badSeed');
end
