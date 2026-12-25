function tests = test_evidence
%TEST_EVIDENCE  dasim.detect(Evidence="ratio", Persist, MirrorSum, vector Threshold): off by default, clear errors, finds a simulated event, equals the study pipeline.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function out = noisy(nCh, fs, seed, bumpCh, bumpBlock)
rs = RandStream('mt19937ar', 'Seed', seed);
N = round(8 * fs);  X = 1e-9 * randn(rs, nCh, N);
if nargin > 3
    t0 = round((bumpBlock - 1) * 0.5 * fs) + 1;  t1 = t0 + round(0.5 * fs) - 1;
    X(bumpCh + (-2:2), t0:t1) = X(bumpCh + (-2:2), t0:t1) + 6e-9 * randn(rs, 5, t1 - t0 + 1);
end
out = struct('dL', X, 'z', (0:nCh-1) * 1.0, 't', (0:N-1) / fs, 'fs', fs);
end

function testDefaultsUnchanged(tc)
o = noisy(80, 500, 1);
a = dasim.detect(o, BlockSeconds=0.5);  b = dasim.detect(o, BlockSeconds=0.5, Evidence="classic", Persist=1);
tc.verifyEqual([a.score a.position a.Block], [b.score b.position b.Block], 'AbsTol', 0);
end

function testRatioFindsTheBurst(tc)
o = noisy(80, 500, 2, 40, 9);
h = dasim.detect(o, BlockSeconds=0.5, Evidence="ratio", Persist=3);
tc.verifyEqual(h.channel, 40, 'AbsTol', 2);
tc.verifyTrue(h.Block >= 8 && h.Block <= 10);
end

function testMirrorSumAddsTheTwoCopies(tc)
o = noisy(120, 500, 3, 30, 4);  o2 = noisy(120, 500, 3, 30, 4);
o2.dL(70 + (-2:2), 1:end) = o2.dL(70 + (-2:2), 1:end);
a = dasim.detect(o, BlockSeconds=0.5, Evidence="ratio");
b = dasim.detect(o, BlockSeconds=0.5, Evidence="ratio", MirrorSum=100);
tc.verifyTrue(isfinite(b.score));
tc.verifyEqual(a.channel, 30, 'AbsTol', 2);
tc.verifyEqual(b.channel, 30, 'AbsTol', 2);
% a burst at c and at 100 - c: the combined score is higher than the score of either alone
rs = RandStream('mt19937ar', 'Seed', 4);  X = 1e-9 * randn(rs, 120, 4000);
X(28:32, 1000:1249) = X(28:32, 1000:1249) + 2.5e-9 * randn(rs, 5, 250);  X(68:72, 1000:1249) = X(68:72, 1000:1249) + 2.5e-9 * randn(rs, 5, 250);
o3 = struct('dL', X, 'z', (0:119) * 1.0, 't', (0:3999) / 500, 'fs', 500);
s1 = dasim.detect(o3, BlockSeconds=0.5, Evidence="ratio");  s2 = dasim.detect(o3, BlockSeconds=0.5, Evidence="ratio", MirrorSum=100);
tc.verifyGreaterThan(s2.score, s1.score);
end

function testZoneThresholdVector(tc)
o = noisy(80, 500, 5, 70, 3);
h = dasim.detect(o, BlockSeconds=0.5, Evidence="ratio", Threshold=[1e6 1e6 1e6 0.001]);   % channel 70 is in zone 4
tc.verifyTrue(h.detected);
h = dasim.detect(o, BlockSeconds=0.5, Evidence="ratio", Threshold=[0.001 0.001 0.001 1e6]);
tc.verifyFalse(h.detected);
end

function testErrorsSayHowToCorrect(tc)
o = noisy(80, 500, 6);
tc.verifyError(@() dasim.detect(o, Evidence="ratio"), 'dasim:detect:ratioNeedsBlocks');
tc.verifyError(@() dasim.detect(o, BlockSeconds=0.5, Persist=3), 'dasim:detect:needsRatio');
tc.verifyError(@() dasim.detect(o, Threshold=[1 -1]), 'dasim:detect:badThreshold');
end

function testEqualsTheStudyPipeline(tc)
% the study (validation/tileScores.m, type "ratio", whole-cable median, no baseline) and detect give the same score on a record that is already a tile
o = noisy(80, 500, 7, 40, 5);
h = dasim.detect(o, BlockSeconds=0.5, Evidence="ratio", Persist=5, Band=[2 200]);
nb = 250;  X = o.dL;  Xf = dasim.internal.bandpass(X, 500, [2 200], 2);
Eb = squeeze(mean(reshape(Xf(:, 1:16*nb).^2, 80, nb, 16), 2));
Z = log(Eb ./ median(Eb, 1) + 1e-12);  Z = movmean(Z, 5, 1);  Z = movmean(Z, 5, 2);  ok = 9:72;
tc.verifyEqual(h.score, max(max(Z(ok, :))), 'RelTol', 1e-12);
end
