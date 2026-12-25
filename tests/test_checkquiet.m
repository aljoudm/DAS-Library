function tests = test_checkquiet
%TEST_CHECKQUIET  dasim.checkQuiet finds loud channels, a returning cable (activity repeated at s - c) and an edge effect, and stays silent on white noise.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function o = noise(seed, nCh, nT)
rs = RandStream('mt19937ar', 'Seed', seed);
o = struct('dL', 1e-9 * randn(rs, nCh, nT), 'z', (0:nCh-1) * 1.0, 't', (0:nT-1) / 500, 'fs', 500);
end

function testWhiteNoiseIsQuiet(tc)
res = dasim.checkQuiet({noise(1, 300, 4000), noise(2, 300, 4000), noise(3, 300, 4000)}, Warn=false);
tc.verifyEmpty(res.Problems);
end

function testLoudChannels(tc)
o = noise(4, 300, 4000);  o.dL(50:80, :) = 30 * o.dL(50:80, :);
tc.verifyWarning(@() dasim.checkQuiet(o), 'dasim:checkQuiet:loudChannels');
res = dasim.checkQuiet(o, Warn=false);  tc.verifyGreaterThan(res.LoudChannels, 0.05);
end

function testLoudRecording(tc)
a = noise(5, 200, 3000);  b = noise(6, 200, 3000);  c = noise(7, 200, 3000);  c.dL = 8 * c.dL;
res = dasim.checkQuiet({a, b, c}, Warn=false);
tc.verifyTrue(any(contains(res.Problems, 'Recording 3 is')));
end

function testReturningCableIsFound(tc)
nCh = 400;  nT = 4000;  rs = RandStream('mt19937ar', 'Seed', 8);
X = 1e-9 * randn(rs, nCh, nT);  S = 395;
for k = 1:12                                    % bursts at c and at S - c
    t0 = 100 + 280 * k;  c = 20 + 25 * k;  amp = 6e-9 * randn(rs, 1, 250);
    X(c, t0:t0 + 249) = X(c, t0:t0 + 249) + amp;  X(S - c, t0:t0 + 249) = X(S - c, t0:t0 + 249) + amp .* (1 + 0.2 * randn(rs, 1, 250));
end
% broad activity everywhere in the pairs: channels 20..320 all active in bursts together with their partner
for c = 25:150                                    % each channel pair its own bursts, at the same times at c and S - c
    for k = 1:6
        t0 = randi(rs, nT - 120);  amp = 3e-9 * randn(rs, 1, 100);
        X(c, t0:t0 + 99) = X(c, t0:t0 + 99) + amp;  X(S - c, t0:t0 + 99) = X(S - c, t0:t0 + 99) + amp;
    end
end
o = struct('dL', X, 'z', (0:nCh-1) * 1.0, 't', (0:nT-1) / 500, 'fs', 500);
res = dasim.checkQuiet(o, Warn=false);
tc.verifyEqual(res.Repeat.Sum, S, 'AbsTol', 1);
tc.verifyTrue(any(contains(res.Problems, 'repeats at channel sum')));
end

function testEdgeEffect(tc)
o = noise(9, 200, 4000);  t = (0:3999) / 500;  o.dL = o.dL + 4e-9 * (t / t(end)) .* (1 + 2 * rand(200, 1));
res = dasim.checkQuiet(o, Warn=false);
tc.verifyTrue(any(res.EdgeEffect > 1.1));
tc.verifyTrue(any(contains(res.Problems, 'EdgePad=true')));
end

function testErrorsSayHowToCorrect(tc)
tc.verifyError(@() dasim.checkQuiet({}), 'dasim:checkQuiet:badInput');
tc.verifyError(@() dasim.checkQuiet({struct('a', 1)}), 'dasim:checkQuiet:badInput');
tc.verifyError(@() dasim.checkQuiet(noise(1, 100, 1000), Band=[8 400]), 'dasim:checkQuiet:badBand');
end
