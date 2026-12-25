function tests = test_import_noise
%TEST_IMPORT_NOISE  dasim.importRecording, calibrate(Background=), plotWaterfall on imported data, dasim.noiseFromRecording, simulate(NoiseModel=).
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
tc.TestData.dev = dasim.device("generic", FiberLength=400, Resolution=10, PulseRate=1000);
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function [out, rec] = simOut(tc, seed, varargin)
ev = dasim.event("walking", Position=200, Coupling=1);
rec = dasim.simulate(tc.TestData.dev, ev, varargin{:}, Duration=2, Seed=seed);
out = dasim.process(rec);
end

function testImportGivesSameDetection(tc)
out0 = simOut(tc, 11);
imp = dasim.importRecording(out0.dL, SamplingRate=out0.fs, ChannelSpacing=tc.TestData.dev.ChannelSpacing, Units="m");
a = dasim.detect(out0);  b = dasim.detect(imp);
verifyEqual(tc, [a.score a.channel], [b.score b.channel]);
verifyEqual(tc, imp.Source, "imported");
verifyTrue(tc, all(isfield(imp, fieldnames(out0))), 'imported structure lacks a field of dasim.process');
fig = dasim.plotWaterfall(imp, b, Visible=false);  verifyClass(tc, fig, 'matlab.ui.Figure');  close(fig);
end

function testUnknownIsStoredNotGuessed(tc)
imp = dasim.importRecording(randn(60, 400), SamplingRate=500, ChannelSpacing=1);
verifyEqual(tc, imp.Units, "unknown");  verifyEqual(tc, imp.GaugeLength, "unknown");  verifyTrue(tc, isnan(imp.MaxDL));
verifyError(tc, @() dasim.internal.requireKnown(imp, 'gauge', 'test'), 'dasim:importRecording:unknownGauge');
verifyError(tc, @() dasim.internal.requireKnown(imp, 'units', 'test'), 'dasim:importRecording:unknownUnits');
imp2 = dasim.importRecording(randn(20, 400), SamplingRate=500, ChannelSpacing=1, GaugeLength=10, Units="nm");
verifyEqual(tc, imp2.Units, "m");  verifyLessThan(tc, max(abs(imp2.dL(:))), 1e-7);      % nm converted to metres
dasim.internal.requireKnown(imp2, 'gauge', 'test');                                    % known: no error
fig = dasim.plotWaterfall(imp, Visible=false);  close(fig);                            % unknown units: shown as they are
end

function testMissingValuesGiveClearErrors(tc)
X = randn(20, 400);
verifyError(tc, @() dasim.importRecording(X, ChannelSpacing=1), 'dasim:importRecording:noSamplingRate');
verifyError(tc, @() dasim.importRecording(X, SamplingRate=500), 'dasim:importRecording:noChannelSpacing');
verifyError(tc, @() dasim.importRecording(X, SamplingRate=500, ChannelSpacing=1, GaugeLength="ten"), 'dasim:importRecording:badGauge');
verifyError(tc, @() dasim.importRecording(X, SamplingRate=500, ChannelSpacing=1, GaugeLength=-3), 'dasim:importRecording:badGauge');
X(3, 5) = NaN;
verifyError(tc, @() dasim.importRecording(X, SamplingRate=500, ChannelSpacing=1), 'dasim:importRecording:notFinite');
verifyError(tc, @() dasim.importRecording("no_such_file.h5", Dataset="/x", SamplingRate=500, ChannelSpacing=1), 'dasim:importRecording:noFile');
verifyError(tc, @() dasim.importRecording(randn(2, 3), SamplingRate=500, ChannelSpacing=1), 'dasim:importRecording:tooSmall');
verifyError(tc, @() dasim.importRecording(randn(20, 400), SamplingRate=500, ChannelSpacing=1, Channels=[5 30]), 'dasim:importRecording:badRange');
end

function testHdf5AndOptions(tc)
f = [tempname '.h5'];  cleanup = onCleanup(@() delete(f));
X = int16(round(1000 * randn(30, 2000)));
h5create(f, '/d', size(X), 'Datatype', 'int16');  h5write(f, '/d', X);
a = dasim.importRecording(f, Dataset="/d", SamplingRate=1000, ChannelSpacing=2, Channels=[5 14], Samples=[11 510]);
verifyEqual(tc, size(a.dL), [10 500]);  verifyEqual(tc, a.dL, single(double(X(5:14, 11:510))));
verifyEqual(tc, a.z, (0:9) * 2);
b = dasim.importRecording(X.', SamplingRate=1000, ChannelSpacing=2, Orientation="time-by-channels", Channels=[5 14], Samples=[11 510]);
verifyEqual(tc, b.dL, a.dL);
d = dasim.importRecording(X, SamplingRate=1000, ChannelSpacing=2, Decimate=4, RemoveMean=true);
verifyEqual(tc, d.fs, 250);  verifyEqual(tc, size(d.dL, 2), 500);  verifyLessThan(tc, max(abs(mean(d.dL, 2))), 1e-3);
% wrapped counts: a ramp that wraps every 65536 is unwrapped
w = single(mod(0:7000:70000*3, 65536)) - 32768;  w = repmat(double(w(1:30)), 20, 1);
u = dasim.importRecording(w, SamplingRate=100, ChannelSpacing=1, UnwrapPeriod=65536);
verifyTrue(tc, all(abs(diff(u.dL(1, :))) < 8000));
verifyError(tc, @() dasim.importRecording(f, SamplingRate=1000, ChannelSpacing=2), 'dasim:importRecording:noDataset');
end

function testCalibrateOnRealBackground(tc)
bg = cell(1, 9);
for i = 1:9
    rec = dasim.simulate(tc.TestData.dev, [], Duration=2, Seed=100 + 10*i);
    bg{i} = dasim.importRecording(dasim.process(rec).dL, SamplingRate=1000, ChannelSpacing=tc.TestData.dev.ChannelSpacing, Units="m");
end
cal = dasim.calibrateThreshold([], Background=bg, FalseAlarmRate=0.1);
verifyEqual(tc, cal.Threshold, max(cal.Scores));                       % k = ceil(10*0.9) = 9 = the largest
verifyEqual(tc, cal.NumRuns, 9);
verifyError(tc, @() dasim.calibrateThreshold([], Background=bg(1:8), FalseAlarmRate=0.1), 'dasim:calibrateThreshold:tooFewRuns');
verifyError(tc, @() dasim.calibrateThreshold([], FalseAlarmRate=0.1), 'dasim:calibrateThreshold:needDevice');
end

function testNoiseModelRecoversNoisyChannels(tc)
nz = struct('Fraction', 0.05, 'Boost', 10);
rec = dasim.simulate(tc.TestData.dev, [], Duration=4, Seed=21, NoisyChannels=nz);
out = dasim.process(rec);
nm = dasim.noiseFromRecording(out);
verifyGreaterThan(tc, nm.RecordingRatios(1), 3);                       % a clearly louder channel group exists (boost 10, smoothed by gauge and window)
verifyGreaterThan(tc, nm.NoisyFraction, 0);
verifyEqual(tc, nm.Units, "m");  verifyEqual(tc, numel(nm.Shape), 64);  verifyEqual(tc, mean(nm.Shape), 1, RelTol=1e-9);
clean = dasim.noiseFromRecording(dasim.process(dasim.simulate(tc.TestData.dev, [], Duration=4, Seed=31)));
verifyLessThan(tc, clean.NoisyFraction, 0.03);                          % no fixed noisy channels: (almost) none found
verifyError(tc, @() dasim.noiseFromRecording(struct('a', 1)), 'dasim:noiseFromRecording:badInput');
verifyError(tc, @() dasim.noiseFromRecording(out, Band=[8 900]), 'dasim:noiseFromRecording:badBand');
end

function testSimulateWithNoiseModel(tc)
dev = tc.TestData.dev;
out = dasim.process(dasim.simulate(dev, [], Duration=4, Seed=21, NoisyChannels=struct('Fraction', 0.05, 'Boost', 10)));
nm = dasim.noiseFromRecording(out);
r0 = RandStream.getGlobalStream;  s0 = r0.State;
a = dasim.simulate(dev, [], Duration=1, Seed=40, NoiseModel=nm);
verifyEqual(tc, r0.State, s0);                                           % global stream untouched
b = dasim.simulate(dev, [], Duration=1, Seed=40, NoiseModel=nm);
verifyEqual(tc, a.field, b.field);                                       % reproducible
c = dasim.simulate(dev, [], Duration=1, Seed=40);
verifyNotEqual(tc, a.field, c.field);
d = dasim.simulate(dev, [], Duration=1, Seed=40, NoiseModel=[]);
verifyEqual(tc, c.field, d.field);                                       % off = identical
verifyError(tc, @() dasim.simulate(dev, [], Duration=1, Seed=40, NoiseModel=nm, NoisyChannels=struct('Fraction', 0.05, 'Boost', 10)), 'dasim:simulate:noiseOptions');
dev2 = dasim.device("generic", FiberLength=400, Resolution=10, PulseRate=500);
verifyError(tc, @() dasim.simulate(dev2, [], Duration=1, Seed=40, NoiseModel=nm), 'dasim:simulate:noiseModelMismatch');
verifyError(tc, @() dasim.simulate(dev, [], Duration=1, Seed=40, NoiseModel=struct('x', 1)), 'dasim:simulate:badNoiseModel');
end

function testMatchLevelAndUnknownUnits(tc)
dev = tc.TestData.dev;
nz = struct('Fraction', 0.05, 'Boost', 3);
out = dasim.process(dasim.simulate(dev, [], Duration=4, Seed=21, NoisyChannels=nz));
imp = dasim.importRecording(out.dL, SamplingRate=out.fs, ChannelSpacing=dev.ChannelSpacing);          % units and gauge unknown
nmU = dasim.noiseFromRecording(imp);
verifyError(tc, @() dasim.simulate(dev, [], Duration=1, Seed=3, NoiseModel=nmU, MatchLevel=true), 'dasim:importRecording:unknownUnits');
imp = dasim.importRecording(out.dL, SamplingRate=out.fs, ChannelSpacing=dev.ChannelSpacing, Units="m");
nmM = dasim.noiseFromRecording(imp);
verifyError(tc, @() dasim.simulate(dev, [], Duration=1, Seed=3, NoiseModel=nmM, MatchLevel=true), 'dasim:importRecording:unknownGauge');
imp = dasim.importRecording(out.dL, SamplingRate=out.fs, ChannelSpacing=dev.ChannelSpacing, Units="m", GaugeLength=dev.GaugeLength * 2);
verifyError(tc, @() dasim.simulate(dev, [], Duration=1, Seed=3, NoiseModel=dasim.noiseFromRecording(imp), MatchLevel=true), 'dasim:simulate:gaugeMismatch');
imp = dasim.importRecording(out.dL, SamplingRate=out.fs, ChannelSpacing=dev.ChannelSpacing, Units="m", GaugeLength=dev.GaugeLength);
nm = dasim.noiseFromRecording(imp);
sim = dasim.process(dasim.simulate(dev, [], Duration=2, Seed=60, NoiseModel=nm, MatchLevel=true));
lv = median(dasim.internal.noiseStats(sim.dL, sim.fs, nm.Band));
verifyEqual(tc, lv, nm.Level, RelTol=0.15);
end

function out = synthetic(level, nNoisy, seed)
% 100 channels, 2 m apart, 1000 Hz (the device of these tests), 4 s: white noise of rms `level`; the first nNoisy channels (spread along the fibre) are 8 times louder
rs = RandStream('mt19937ar', 'Seed', seed);
dL = level * randn(rs, 100, 4000);
k = round(linspace(10, 90, nNoisy));  dL(k, :) = 8 * dL(k, :);
out = struct('dL', dL, 'z', (0:99) * 2.0, 'fs', 1000);
end

function testLouderRecordingIsNotNoisy(tc)
% 8 recordings without noisy channels, one of them 10 times louder: every recording is judged against its own level
rec = cell(1, 8);
for i = 1:8, rec{i} = synthetic(1e-9 * (1 + 9 * (i == 8)), 0, i); end
nm = dasim.noiseFromRecording(rec);
verifyLessThan(tc, nm.NoisyFraction, 0.01);
verifyLessThan(tc, nm.Fractions(8), 0.03);
end

function testNoisyChannelsFoundPerRecordingAndDrawn(tc)
% recordings with 0, 5 and 10 noisy channels of 100, at different loudness: found per recording, one drawn per simulated run
rec = {synthetic(1e-9, 0, 1), synthetic(5e-9, 5, 2), synthetic(2e-9, 10, 3)};
nm = dasim.noiseFromRecording(rec);
verifyEqual(tc, nm.Fractions, [0 0.05 0.10], AbsTol=0.011);
verifyEqual(tc, nm.RecordingRatios(2:3), [8 8], RelTol=0.2);
dev = tc.TestData.dev;
seen = zeros(1, 3);
for s = 100:10:300
    r = dasim.simulate(dev, [], Duration=0.05, Seed=s, NoiseModel=nm);
    seen(r.NoiseModelUsed.Recording) = seen(r.NoiseModelUsed.Recording) + 1;
    fr = nm.Fractions(r.NoiseModelUsed.Recording);
    verifyEqual(tc, numel(r.NoisyChannels), (fr > 0) * max(1, round(fr * dev.NumChannels)));
end
verifyTrue(tc, all(seen > 0), 'every recording of the model should be drawn at least once in 21 runs');
% Group: two windows of one recording are one recording
nmG = dasim.noiseFromRecording({synthetic(1e-9, 0, 1), synthetic(1e-9, 10, 2), synthetic(2e-9, 10, 3)}, Group=[1 1 2]);
verifyEqual(tc, nmG.NumRecordings, 2);  verifyEqual(tc, nmG.Fractions(1), 0.05, AbsTol=0.011);
verifyError(tc, @() dasim.noiseFromRecording(rec, Group=[1 2]), 'dasim:noiseFromRecording:badGroup');
end

function testAdaptNoiseRules(tc)
dev = tc.TestData.dev;                                                    % 1000 Hz, 2 m
nm = dasim.noiseFromRecording({synthetic(1e-9, 0, 1), synthetic(2e-9, 5, 2)});
slow = dasim.device("generic", FiberLength=400, Resolution=10, PulseRate=500);
verifyError(tc, @() dasim.simulate(slow, [], Duration=0.2, Seed=3, NoiseModel=nm), 'dasim:simulate:noiseModelMismatch');
% slower rate and coarser spacing FAILED their check on real data: locked
verifyError(tc, @() dasim.simulate(slow, [], Duration=0.2, Seed=3, NoiseModel=nm, AdaptNoise=true), 'dasim:simulate:noiseAdaptLocked');
coarse = dasim.device("generic", FiberLength=400, Resolution=10, ChannelSpacing=4, PulseRate=1000);
verifyError(tc, @() dasim.simulate(coarse, [], Duration=0.2, Seed=3, NoiseModel=nm, AdaptNoise=true), 'dasim:simulate:noiseAdaptLocked');
% the unlocked code (used by validation/noiseModelLoo.m): recorded, folding changes the colour and not the power
a = dasim.simulate(slow, [], Duration=0.2, Seed=3, NoiseModel=nm, AdaptNoise=true, UnlockAdapt=true);
b = dasim.simulate(slow, [], Duration=0.2, Seed=3, NoiseModel=nm, AdaptNoise=true, UnlockAdapt=true, AntiAlias=true);
verifyTrue(tc, contains(a.NoiseAdapted(1), "rate"));  verifyNotEqual(tc, a.field, b.field);
verifyLessThan(tc, abs(double(mean(abs(a.field(:)).^2) / mean(abs(b.field(:)).^2)) - 1), 0.05);
verifyWarning(tc, @() dasim.simulate(coarse, [], Duration=0.2, Seed=3, NoiseModel=nm, AdaptNoise=true, UnlockAdapt=true), 'dasim:simulate:noiseChannelSpacing');
% exact match: nothing adapted
c = dasim.simulate(dev, [], Duration=0.2, Seed=3, NoiseModel=nm, AdaptNoise=true);
verifyEmpty(tc, c.NoiseAdapted);
% a faster device and a finer spacing are errors even with AdaptNoise
fast = dasim.device("generic", FiberLength=400, Resolution=10, PulseRate=2000);
verifyError(tc, @() dasim.simulate(fast, [], Duration=0.2, Seed=3, NoiseModel=nm, AdaptNoise=true), 'dasim:simulate:noiseModelExtrapolation');
fine = dasim.device("generic", FiberLength=400, Resolution=10, ChannelSpacing=1, PulseRate=1000);
verifyError(tc, @() dasim.simulate(fine, [], Duration=0.2, Seed=3, NoiseModel=nm, AdaptNoise=true), 'dasim:simulate:noiseModelExtrapolation');
% a different (known) gauge: warning, shape only
nmG = nm;  nmG.GaugeLength = 10;
g2 = dasim.device("generic", FiberLength=400, Resolution=10, PulseRate=1000, GaugeLength=40);
verifyWarning(tc, @() dasim.simulate(g2, [], Duration=0.2, Seed=3, NoiseModel=nmG, AdaptNoise=true), 'dasim:simulate:noiseGaugeDiffers');
end
