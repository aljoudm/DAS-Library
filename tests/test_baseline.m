function tests = test_baseline
%TEST_BASELINE  dasim.channelBaseline, detect(Baseline=...), simulate(SiteSeed=...): off by default, clear errors, and it works on a simulated site.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function out = noiseOut(nCh, fs, seed)
rs = RandStream('mt19937ar', 'Seed', seed);
N = round(4 * fs);
out = struct('dL', 1e-9 * randn(rs, nCh, N), 'z', (0:nCh-1) * 1.0, 't', (0:N-1) / fs, 'fs', fs);
end

function testSiteSeedDefaultIsTheOldResult(tc)
dev = dasim.device("generic", FiberLength=200, GaugeLength=10);
ev = dasim.event("walking", Position=100);
a = dasim.simulate(dev, ev, Duration=1, Seed=5);
b = dasim.simulate(dev, ev, Duration=1, Seed=5, SiteSeed=5);
c = dasim.simulate(dev, ev, Duration=1, Seed=5, SiteSeed=105);
verifyEqual(tc, a.field, b.field);
verifyNotEqual(tc, a.field, c.field);
verifyEqual(tc, a.SiteSeed, 5);
end

function testSameSiteSameNoisyChannelsOtherNoise(tc)
dev = dasim.device("generic", FiberLength=200, GaugeLength=10);
nc = struct(Fraction=0.1, Boost=10);
a = dasim.simulate(dev, [], Duration=1, Seed=1000, SiteSeed=50, NoisyChannels=nc);
b = dasim.simulate(dev, [], Duration=1, Seed=2000, SiteSeed=50, NoisyChannels=nc);
c = dasim.simulate(dev, [], Duration=1, Seed=1000, SiteSeed=60, NoisyChannels=nc);
verifyEqual(tc, a.NoisyChannels, b.NoisyChannels);
verifyNotEqual(tc, a.NoisyChannels, c.NoisyChannels);
verifyNotEqual(tc, a.field, b.field);                         % other receiver noise
% same fibre: the noise-free recordings of the same site are identical
a0 = dasim.simulate(dev, [], Duration=1, Seed=1000, SiteSeed=50, Noise=false);
b0 = dasim.simulate(dev, [], Duration=1, Seed=2000, SiteSeed=50, Noise=false);
verifyEqual(tc, a0.field, b0.field);
end

function testDetectDefaultUnchangedByBaselineOption(tc)
out = noiseOut(100, 500, 3);
a = dasim.detect(out);  b = dasim.detect(out, Baseline=[]);
verifyEqual(tc, [a.score a.position a.channel], [b.score b.position b.channel]);
verifyFalse(tc, a.Baseline);
end

function testBaselineStructureAndMedian(tc)
q1 = noiseOut(100, 500, 1);  q2 = noiseOut(100, 500, 2);  q3 = noiseOut(100, 500, 3);
q3.dL(10, :) = 100 * q3.dL(10, :);                            % a transient channel in one of three recordings
b = dasim.channelBaseline({q1, q2, q3});
verifyEqual(tc, b.NumRecordings, 3);  verifyEqual(tc, size(b.E0), [1 100]);  verifyEqual(tc, b.Band, [8 200]);
b1 = dasim.channelBaseline(q1);
verifyLessThan(tc, b.E0(10) / b1.E0(10), 3);                   % the median is not decided by the one loud recording
verifyEqual(tc, b.Seconds, 12, AbsTol=1e-9);
end

function testBaselineHidesNoisyChannelsAndKeepsLongEvent(tc)
% channels 30 and 60 are always 10 times louder; a weak 40 Hz tone fills the whole recording on channel 80
fs = 500;  nCh = 100;
quiet = noiseOut(nCh, fs, 11);  quiet.dL([30 60], :) = 10 * quiet.dL([30 60], :);
test = noiseOut(nCh, fs, 12);   test.dL([30 60], :) = 10 * test.dL([30 60], :);
test.dL(80, :) = test.dL(80, :) + 4e-9 * sin(2*pi*40*test.t);
base = dasim.channelBaseline(quiet);
h0 = dasim.detect(test);
h1 = dasim.detect(test, Baseline=base);
hb = dasim.detect(test, Baseline=base, BlockSeconds=0.5, Pool="max");
verifyTrue(tc, h1.Baseline);
verifyNotEqual(tc, round(h0.position), 80);                    % the loud channels win without the baseline
verifyEqual(tc, h1.position, 80, AbsTol=3);
verifyEqual(tc, hb.position, 80, AbsTol=3);
end

function testBaselineErrors(tc)
q = noiseOut(100, 500, 1);
verifyError(tc, @() dasim.channelBaseline([]), 'dasim:channelBaseline:badInput');
verifyError(tc, @() dasim.channelBaseline({}), 'dasim:channelBaseline:badInput');
verifyError(tc, @() dasim.channelBaseline(struct('x', 1)), 'dasim:channelBaseline:badInput');
verifyError(tc, @() dasim.channelBaseline({q, noiseOut(90, 500, 2)}), 'dasim:channelBaseline:channelMismatch');
verifyError(tc, @() dasim.channelBaseline({q, noiseOut(100, 1000, 2)}), 'dasim:channelBaseline:rateMismatch');
q2 = noiseOut(100, 500, 2);  q2.z = q2.z * 2;
verifyError(tc, @() dasim.channelBaseline({q, q2}), 'dasim:channelBaseline:channelMismatch');
verifyError(tc, @() dasim.channelBaseline(noiseOut(100, 300, 2)), 'dasim:channelBaseline:rateTooLow');
q3 = q;  q3.dL(5, 7) = NaN;
verifyError(tc, @() dasim.channelBaseline(q3), 'dasim:channelBaseline:notFinite');
q4 = q;  q4.dL = q4.dL(:, 1:100);
verifyError(tc, @() dasim.channelBaseline(q4), 'dasim:channelBaseline:tooShort');
verifyError(tc, @() dasim.channelBaseline(q, Band=[50 10]), 'dasim:channelBaseline:badBand');
end

function testDetectBaselineMismatchErrors(tc)
q = noiseOut(100, 500, 1);  base = dasim.channelBaseline(q);
verifyError(tc, @() dasim.detect(noiseOut(90, 500, 2), Baseline=base), 'dasim:detect:baselineMismatch');
verifyError(tc, @() dasim.detect(noiseOut(100, 1000, 2), Baseline=base), 'dasim:detect:baselineMismatch');
verifyError(tc, @() dasim.detect(noiseOut(100, 500, 2), Baseline=base, Band=[10 150]), 'dasim:detect:baselineMismatch');
t = noiseOut(100, 500, 2);  t.z = t.z * 1.5;
verifyError(tc, @() dasim.detect(t, Baseline=base), 'dasim:detect:baselineMismatch');
verifyError(tc, @() dasim.detect(noiseOut(100, 500, 2), Baseline=struct('E0', 1)), 'dasim:detect:badBaseline');
verifyError(tc, @() dasim.detect(noiseOut(100, 500, 2), Baseline=5), 'dasim:detect:badBaseline');
end

function testSimulatedSiteWithNoisyChannels(tc)
% the same site (fibre + noisy channels), baseline recorded earlier with other noise: the baseline finds a weak event that the loud channels hide
dev = dasim.device("generic", FiberLength=400, GaugeLength=10);
nc = struct(Fraction=0.05, Boost=10);
quiet = cell(1, 3);
for i = 1:3, quiet{i} = dasim.process(dasim.simulate(dev, [], Duration=4, Seed=7000 + 10*i, SiteSeed=300, NoisyChannels=nc)); end
base = dasim.channelBaseline(quiet);
ev = dasim.event("sine", Position=200, Coupling=3);
out = dasim.process(dasim.simulate(dev, ev, Duration=4, Seed=7100, SiteSeed=300, NoisyChannels=nc));
h0 = dasim.detect(out);  h1 = dasim.detect(out, Baseline=base);
verifyEqual(tc, h1.position, 200, AbsTol=20);
end

function testAboutListsOnlyFunctionsThatExist(tc)
info = dasim.about();
verifyGreaterThan(tc, size(info.Functions, 1), 10);
for i = 1:size(info.Functions, 1)
    verifyNotEmpty(tc, which(['dasim.' char(info.Functions(i, 1))]), "dasim." + info.Functions(i, 1) + " does not exist");
end
verifyNotEmpty(tc, which('dasim.about'));
txt = evalc('dasim.about()');
verifySubstring(tc, txt, 'ex00_start_here');
verifyEmpty(tc, evalc('x = dasim.about();'));
end
