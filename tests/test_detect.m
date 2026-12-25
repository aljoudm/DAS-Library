function tests = test_detect
%TEST_DETECT  dasim.detect and dasim.plotWaterfall: synthetic cases with known answers, plus one simulated event.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox');
tc.TestData.oldPath = addpath(root);
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function out = syntheticOut(tonesHz, toneChannels, amp)
% 100 channels 2 m apart, 2000 Hz, 1 s: white noise 1 nm plus tones on some channels
rs = RandStream('mt19937ar', 'Seed', 3);
fs = 2000;  N = 2000;  nCh = 100;  t = (0:N-1)/fs;
dL = 1e-9 * randn(rs, nCh, N);
for i = 1:numel(tonesHz)
    dL(toneChannels{i}, :) = dL(toneChannels{i}, :) + amp * sin(2*pi*tonesHz(i)*t);
end
out = struct('dL', single(dL), 'z', (0:nCh-1)*2, 't', t, 'fs', fs);
end

function testFindsTheToneChannel(tc)
out = syntheticOut(30, {49:51}, 20e-9);
hit = dasim.detect(out);
verifyTrue(tc, ismember(hit.channel, 49:51));              % 5-channel mean over a 3-channel tone: 49, 50 and 51 tie
verifyEqual(tc, hit.position, out.z(hit.channel));
verifyGreaterThan(tc, hit.score, 100);
end

function testBandSelectsFrequencies(tc)
below = dasim.detect(syntheticOut(4,   {49:51}, 20e-9));         % 4 Hz: below the 8-200 Hz band
above = dasim.detect(syntheticOut(300, {49:51}, 20e-9));         % 300 Hz: above it
inside = dasim.detect(syntheticOut(30, {49:51}, 20e-9));
verifyLessThan(tc, below.score, inside.score/100);
verifyLessThan(tc, above.score, inside.score/100);
% a different band finds the 300 Hz tone
hit = dasim.detect(syntheticOut(300, {49:51}, 20e-9), Band=[250 350]);
verifyLessThanOrEqual(tc, abs(hit.position - 98), 2);         % channels 49-51 lie at 96-100 m
verifyGreaterThan(tc, hit.score, 100);
end

function testEdgeChannelsAreIgnored(tc)
out = syntheticOut([30 30], {2:4, 70:72}, 50e-9);                    % strong tone at the edge, weaker one inside
out.dL(70:72, :) = out.dL(70:72, :) * 0.2;                       % the edge tone is the strongest
hit = dasim.detect(out);
verifyGreaterThan(tc, hit.channel, 8);
verifyTrue(tc, ismember(hit.channel, 70:72));
hit0 = dasim.detect(out, EdgeChannels=0);                        % without the rule the edge wins
verifyLessThan(tc, hit0.channel, 9);
end

function testClearErrors(tc)
out = syntheticOut(30, {49:51}, 20e-9);
low = out;  low.fs = 300;
verifyError(tc, @() dasim.detect(low), 'dasim:internal:pulseRateTooLow');             % 200 Hz band needs >= 400 Hz
verifyError(tc, @() dasim.detect(out, Band=[50 20]), 'dasim:detect:badBand');
verifyError(tc, @() dasim.detect(out, EdgeChannels=50), 'dasim:detect:tooFewChannels');
verifyError(tc, @() dasim.detect(struct('x', 1)), 'dasim:detect:badInput');
end

function testSimulatedWalkingEvent(tc)
d = dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10);
rec = dasim.simulate(d, dasim.event("walking", Position=200), Duration=2, Seed=1);
hit = dasim.detect(dasim.process(rec));
bg  = dasim.detect(dasim.process(dasim.simulate(d, [], Duration=2, Seed=1)));
fprintf('\n   walking at 200 m: detected %.1f m, score %.1f; same seed without event: score %.1f\n', hit.position, hit.score, bg.score);
verifyLessThanOrEqual(tc, abs(hit.position - 200), 20);
verifyGreaterThan(tc, hit.score, bg.score);
end

function testSilentAndNoSideEffects(tc)
out = syntheticOut(30, {49:51}, 20e-9);
s0 = rng;
txt = evalc('hit = dasim.detect(out);');
verifyEmpty(tc, txt);
verifyEqual(tc, rng, s0);
end

function testPlotWaterfall(tc)
d = dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10);
rec = dasim.simulate(d, dasim.event("vehicle", Position=200), Duration=1, Seed=2);
out = dasim.process(rec);
hit = dasim.detect(out);
txt = evalc('fig = dasim.plotWaterfall(out, hit, Truth=rec.truth, Visible=false);');
cleaner = onCleanup(@() close(fig));
verifyEmpty(tc, txt);
verifyEqual(tc, fig.Visible, matlab.lang.OnOffSwitchState.off);
verifyEqual(tc, numel(findobj(fig, 'Type', 'axes')), 2);
fig2 = dasim.plotWaterfall(out, Visible=false);                  % hit computed when not given
close(fig2);
end
