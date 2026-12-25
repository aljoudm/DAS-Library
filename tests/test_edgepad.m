function tests = test_edgepad
%TEST_EDGEPAD  dasim.detect(EdgePad=true) and dasim.channelBaseline(EdgePad=true): off by default; removes the energy that a drift adds to the first and last block.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function out = driftOut(nCh, fs, seed, drift)
rs = RandStream('mt19937ar', 'Seed', seed);
N = round(8 * fs);  t = (0:N-1) / fs;
out = struct('dL', 1e-9 * randn(rs, nCh, N) + drift * 1e-9 * (t / t(end)) .* (1 + 3 * rand(rs, nCh, 1)), 'z', (0:nCh-1) * 1.0, 't', t, 'fs', fs);
end

function testDefaultIsUnchanged(tc)
o = driftOut(60, 500, 1, 3);
a = dasim.detect(o, BlockSeconds=0.5);  b = dasim.detect(o, BlockSeconds=0.5, EdgePad=false);
tc.verifyEqual(a.score, b.score, 'AbsTol', 0);  tc.verifyEqual(a.position, b.position, 'AbsTol', 0);
end

function testDriftWinsTheLastBlockOnlyWithoutPadding(tc)
nLast = [0 0];  nChance = [0 0];
for s = 1:20
    o = driftOut(60, 500, 100 + s, 40);
    h0 = dasim.detect(o, BlockSeconds=0.5);  h1 = dasim.detect(o, BlockSeconds=0.5, EdgePad=true);
    nLast = nLast + [h0.Block == 1 || h0.Block == 16, h1.Block == 1 || h1.Block == 16];
end
tc.verifyGreaterThanOrEqual(nLast(1), 8, 'A strong drift should send the best block to an end without padding.');
tc.verifyLessThan(nLast(2), nLast(1) - 3, 'EdgePad must reduce the number of ends chosen.');
end

function testWhiteNoiseNotWorse(tc)
n = 0;
for s = 1:30
    o = driftOut(60, 500, 300 + s, 0);
    h = dasim.detect(o, BlockSeconds=0.5, EdgePad=true);  n = n + (h.Block == 1 || h.Block == 16);
end
tc.verifyLessThanOrEqual(n, 9, 'Padding must not push the best block to the ends for white noise (chance 2 of 16).');
end

function testBaselineAcceptsEdgePad(tc)
o = driftOut(60, 500, 5, 2);
b = dasim.channelBaseline(o, EdgePad=true);
tc.verifySize(b.E0, [1 60]);
h = dasim.detect(o, Baseline=b, EdgePad=true);
tc.verifyTrue(h.Baseline);
end

function testShortRecordingStillWorks(tc)
o = driftOut(40, 100, 9, 1);  o.dL = o.dL(:, 1:30);  o.t = o.t(1:30);
h = dasim.detect(o, Band=[8 40], EdgePad=true);
tc.verifyTrue(isfinite(h.score));
end

function testNoiseModelEdgePad(tc)
o = driftOut(40, 500, 21, 20);
a = dasim.noiseFromRecording(o);  b = dasim.noiseFromRecording(o, EdgePad=false);  c = dasim.noiseFromRecording(o, EdgePad=true);
tc.verifyEqual(a.Level, c.Level, "AbsTol", 0);   % default is EdgePad=true
tc.verifyLessThan(c.Level, b.Level, 'A drift adds energy at the ends of the FFT band-pass; the padded level must be lower.');
end
