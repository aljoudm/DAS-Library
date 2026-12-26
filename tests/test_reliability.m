function tests = test_reliability
%TEST_RELIABILITY  Properties that must hold (linearity, shift, same seed, independent events), results repeatable from their stored information, wrong inputs stop with a clear message.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
tc.TestData.dev = dasim.device("generic", FiberLength=300, PulseRate=1000);
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

% ---------------------------------------------------------------- properties
function testDoublingElongationDoublesSignal(tc)
dev = tc.TestData.dev;
a = dasim.process(dasim.simulate(dev, dasim.event("sine", Position=150, Coupling=0.01), Noise=false, Duration=1, Seed=4));
b = dasim.process(dasim.simulate(dev, dasim.event("sine", Position=150, Coupling=0.02), Noise=false, Duration=1, Seed=4));
tc.verifyEqual(double(norm(b.dL, 'fro') / norm(a.dL, 'fro')), 2, 'RelTol', 0.02);
tc.verifyLessThan(max(abs(double(b.dL(:)) - 2 * double(a.dL(:)))), 0.05 * max(abs(double(a.dL(:)))));
end

function testMovingEventMovesDetection(tc)
dev = tc.TestData.dev;  sp = dev.ChannelSpacing;
p = zeros(1, 2);  pos = [100 180];
for i = 1:2
    o = dasim.process(dasim.simulate(dev, dasim.event("running", Position=pos(i), Coupling=2), Duration=2, Seed=9));
    p(i) = dasim.detect(o).position;
end
tc.verifyEqual(p(2) - p(1), 80, 'AbsTol', 3 * sp);
end

function testSameSeedSameResult(tc)
dev = tc.TestData.dev;  ev = dasim.event("walking", Position=120);
a = dasim.simulate(dev, ev, Duration=1, Seed=5);  b = dasim.simulate(dev, ev, Duration=1, Seed=5);  c = dasim.simulate(dev, ev, Duration=1, Seed=15);
tc.verifyEqual(a.field, b.field);
tc.verifyNotEqual(a.field, c.field);
h1 = dasim.detect(dasim.process(a));  h2 = dasim.detect(dasim.process(b));
tc.verifyEqual([h1.position h1.score], [h2.position h2.score]);
end

function testSeedDoesNotTouchGlobalStream(tc)
rng(77);  x = rand;  rng(77);
dasim.simulate(tc.TestData.dev, dasim.event("walking", Position=120), Duration=1, Seed=5);
tc.verifyEqual(rand, x);
end

function testFarEventsDoNotInfluenceEachOther(tc)
dev = tc.TestData.dev;
e1 = dasim.event("sine", Position=60, Coupling=0.01);  e2 = dasim.event("sine", Position=240, Coupling=0.01);
a = dasim.process(dasim.simulate(dev, e1, Noise=false, Duration=1, Seed=6));
b = dasim.process(dasim.simulate(dev, e2, Noise=false, Duration=1, Seed=6));
ab = dasim.process(dasim.simulate(dev, [e1 e2], Noise=false, Duration=1, Seed=6));
tc.verifyLessThan(max(abs(double(ab.dL(:)) - double(a.dL(:)) - double(b.dL(:)))), 0.05 * max(abs(double(ab.dL(:)))));
end

% ---------------------------------------------------------------- stored information repeats a result
function testRecordingRepeatsFromStoredInformation(tc)
dev = tc.TestData.dev;
rec = dasim.simulate(dev, dasim.event("digging", Position=100), Duration=1, Seed=3, NoisyChannels=struct(Fraction=0.05, Boost=5));
s = load(saveRec(rec));
tc.verifyEqual(s.rec.Version, dasim.version());
tc.verifyEqual(s.rec.Options.Seed, 3);
r2 = dasim.reproduce(s.rec);
tc.verifyEqual(r2.field, rec.field);
tc.verifyEqual(r2.NoisyChannels, rec.NoisyChannels);
end

function testThresholdRepeatsFromStoredInformation(tc)
cal = dasim.calibrateThreshold(tc.TestData.dev, FalseAlarmRate=0.1, NumRuns=20, Duration=1, Seed=11);
tc.verifyEqual(cal.Version, dasim.version());
nv = namedargs2cell(cal.Options);
cal2 = dasim.calibrateThreshold(tc.TestData.dev, nv{:});
tc.verifyEqual(cal2.Threshold, cal.Threshold);
end

function testEvaluateStoresVersionAndOptions(tc)
dev = tc.TestData.dev;  recs = {};  lab = {};
for i = 1:22
    if i <= 20, ev = []; else, ev = dasim.event("running", Position=100 + 30 * (i - 21), Coupling=2); end
    recs{i} = dasim.process(dasim.simulate(dev, ev, Duration=1, Seed=100 + 10 * i)); %#ok<AGROW>
    if i <= 20, lab{i} = []; else, lab{i} = 100 + 30 * (i - 21); end %#ok<AGROW>
end
res = dasim.evaluate("mean", recs, lab, Seed=7);
tc.verifyEqual(res.Version, dasim.version());
tc.verifyEqual(res.Options.Seed, 7);
nv = namedargs2cell(res.Options);
res2 = dasim.evaluate("mean", recs, lab, nv{:});
tc.verifyEqual(res2.Threshold, res.Threshold);  tc.verifyEqual(res2.AUC, res.AUC);
end

function testDatasetFileStoresVersionAndOptions(tc)
f = fullfile(tempname + ".h5");  cleanup = onCleanup(@() delete(f));
dev = dasim.device("generic", FiberLength=120, PulseRate=2000);
dasim.makeDataset(dev, f, WindowsPerClass=3, Duration=1, Seed=1, Margin=30);
tc.verifyEqual(string(h5readatt(f, '/', 'toolbox_version')), dasim.version());
o = jsondecode(h5readatt(f, '/', 'options_json'));
tc.verifyEqual(o.Seed, 1);
end

% ---------------------------------------------------------------- wrong inputs stop with a clear message
function testWrongInputsStop(tc)
dev = tc.TestData.dev;  o = dasim.process(dasim.simulate(dev, [], Duration=1, Seed=1));
calls = {
    @() dasim.device("nonexistent")
    @() dasim.device("generic", FiberLength=-5)
    @() dasim.device("generic", PulseRate=0)
    @() dasim.event("notAnEvent")
    @() dasim.simulate(dev, dasim.event("walking", Position=-20), Duration=1)
    @() dasim.event("walking", Position=100, Speed=-1)
    @() dasim.simulate(dev, dasim.event("walking", Position=5000), Duration=1)
    @() dasim.simulate(dev, [], Duration=-1)
    @() dasim.simulate(dev, [], Duration=1, Seed=1.5)
    @() dasim.simulate(struct('a', 1))
    @() dasim.process(struct('a', 1))
    @() dasim.detect(struct('a', 1))
    @() dasim.detect(o, Band=[200 8])
    @() dasim.detect(o, Threshold=-1)
    @() dasim.detect(o, Normalize=true)
    @() dasim.detect(o, Alarms=true)
    @() dasim.calibrateThreshold(dev, FalseAlarmRate=0)
    @() dasim.calibrateThreshold(dev, FalseAlarmRate=0.01, NumRuns=5)
    @() dasim.channelBaseline({})
    @() dasim.comparePath(struct('position', 1), struct('a', 1))
    @() dasim.importRecording(randn(5, 5))
    @() dasim.importRecording(randn(5, 5), SamplingRate=-1, ChannelSpacing=1)
    @() dasim.noiseFromRecording(struct('a', 1))
    @() dasim.evaluate("mean", {o}, {[]})
    @() dasim.evaluate("nonexistent", {o}, {[]})
    @() dasim.checkQuiet(struct('a', 1))
    @() dasim.readDataset(fullfile(tempdir, 'does_not_exist.h5'))
    @() dasim.reproduce(struct('a', 1))
    @() dasim.fiber(struct('a', 1))
    @() dasim.plotWaterfall(struct('a', 1), Visible=false)
    @() dasim.exportDASCore(struct('a', 1), fullfile(tempdir, 'x.h5'))
    @() dasim.makeDataset(dev, fullfile(tempdir, 'x.h5'), WindowsPerClass=1)
    };
for i = 1:numel(calls)
    try
        calls{i}();
        tc.verifyFail(sprintf('Call %d (%s) returned without an error.', i, func2str(calls{i})));
    catch err
        tc.verifyNotEmpty(err.message, sprintf('Call %d has an empty message', i));
        tc.verifyTrue(startsWith(err.identifier, 'dasim:') || startsWith(err.identifier, 'MATLAB:validators') || startsWith(err.identifier, 'MATLAB:'), sprintf('Call %d: identifier %s', i, err.identifier));
        tc.verifyGreaterThan(numel(err.message), 25, sprintf('Call %d: message too short: %s', i, err.message));
    end
end
end

function testNaNInRecordingIsRefused(tc)
o = dasim.process(dasim.simulate(tc.TestData.dev, [], Duration=1, Seed=1));  o.dL(10, 20) = NaN;
tc.verifyError(@() dasim.detect(o), 'dasim:detect:nonFinite');
end

function f = saveRec(rec)
f = [tempname '.mat'];  save(f, 'rec');
end
