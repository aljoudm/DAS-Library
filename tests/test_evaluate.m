function tests = test_evaluate
%TEST_EVALUATE  dasim.evaluate: built-in and own detector, simulated recordings, thresholds, intervals, chance level, and errors that say how to correct.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
rs = RandStream('mt19937ar', 'Seed', 11);  n = 60;
recs = cell(1, n);  labs = cell(1, n);
for i = 1:n
    X = 1e-9 * randn(rs, 120, 2000);  pos = 20 + 80 * rand(rs);
    if mod(i, 3) == 0
        c = round(pos / 1);  X(c + (-2:2), 500:1500) = X(c + (-2:2), 500:1500) + 4e-9 * randn(rs, 5, 1001);  labs{i} = pos;
    end
    recs{i} = struct('dL', X, 'z', (0:119) * 1.0, 't', (0:1999) / 500, 'fs', 500);
end
tc.TestData.recs = recs;  tc.TestData.labs = labs;
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function testBuiltinAndHandleGiveTheSameResult(tc)
r1 = dasim.evaluate("mean", tc.TestData.recs, tc.TestData.labs);
r2 = dasim.evaluate(@(o) dasim.detect(o), tc.TestData.recs, tc.TestData.labs);
tc.verifyEqual(r1.Threshold, r2.Threshold);  tc.verifyEqual(r1.FoundRate, r2.FoundRate);
end

function testFindsStrongEventsAboveChance(tc)
r = dasim.evaluate("mean", tc.TestData.recs, tc.TestData.labs);
tc.verifyGreaterThan(r.DetectionRate(1), 0.8);
tc.verifyGreaterThan(r.FoundRate(1), 0.8);
tc.verifyGreaterThan(r.FoundRate(2), r.ChanceLevel);                    % the lower end of the interval is above chance
tc.verifyGreaterThan(r.AUC(1), 0.9);
tc.verifyEqual(size(r.Table, 1), 60);
end

function testThresholdIsTheQuantileOfQuietScores(tc)
r = dasim.evaluate("mean", tc.TestData.recs, tc.TestData.labs);
q = r.Table.Score(~r.Table.Event);  s = sort(q);
tc.verifyEqual(r.Threshold, s(min(numel(s), ceil((numel(s) + 1) * 0.95))));
end

function testCheckQuietCountsFalseAlarms(tc)
recs = tc.TestData.recs;  labs = tc.TestData.labs;
rs = RandStream('mt19937ar', 'Seed', 99);  more = cell(1, 40);
for i = 1:40, more{i} = struct('dL', 1e-9 * randn(rs, 120, 2000), 'z', (0:119) * 1.0, 't', (0:1999) / 500, 'fs', 500); end
r = dasim.evaluate("mean", recs, labs, CheckQuiet=more);
tc.verifyEqual(r.FalseAlarms(2), 40);
tc.verifyLessThanOrEqual(r.FalseAlarms(1), 8);
tc.verifyGreaterThanOrEqual(r.FalseAlarmsPerHour, 0);
end

function testOwnThresholdNeedsNoQuietRecordings(tc)
recs = tc.TestData.recs(1:3);  labs = {[], [], 50};  recs{3} = tc.TestData.recs{3};
r = dasim.evaluate("mean", recs, labs, Threshold=5);
tc.verifyEqual(r.Threshold, 5);
end

function testErrorsSayHowToCorrect(tc)
recs = tc.TestData.recs;  labs = tc.TestData.labs;
tc.verifyError(@() dasim.evaluate("mean", recs, labs(1:5)), 'dasim:evaluate:labelCount');
tc.verifyError(@() dasim.evaluate("nonsense", recs, labs), 'dasim:evaluate:unknownDetector');
tc.verifyError(@() dasim.evaluate(@(o) 3, recs, labs), 'dasim:evaluate:badDetector');
tc.verifyError(@() dasim.evaluate("mean", recs(1:10), labs(1:10)), 'dasim:evaluate:tooFewQuiet');
tc.verifyError(@() dasim.evaluate("mean", recs, cell(1, 60)), 'dasim:evaluate:noEvents');
tc.verifyError(@() dasim.evaluate("mean", {1}, {5}), 'dasim:evaluate:badRecording');
tc.verifyError(@() dasim.evaluate("mean", recs, [labs(1:59), {'x'}]), 'dasim:evaluate:badLabel');
try
    dasim.evaluate("mean", recs(1:10), labs(1:10));
catch e
    tc.verifyTrue(contains(e.message, '19') && contains(e.message, 'Threshold'), 'The message must say how many quiet recordings are needed and the way out.');
end
end

function testSimulatedRecordingsWithTruth(tc)
dev = dasim.device("generic", FiberLength=200, PulseRate=1000, GaugeLength=10, Resolution=10, ChannelSpacing=2, PeakPower=0.1);
recs = cell(1, 24);  labs = cell(1, 24);
for i = 1:24
    if mod(i, 4) == 0, ev = dasim.event("walking", Position=60 + 3*i); else, ev = []; end
    rec = dasim.simulate(dev, ev, Duration=3, Seed=10*i);  recs{i} = dasim.process(rec);
    if ~isempty(ev), labs{i} = rec.truth(1); end
end
r = dasim.evaluate("mean", recs, labs, FalseAlarmRate=0.1);
tc.verifyTrue(isfinite(r.DetectionRate(1)));
tc.verifyEqual(sum(r.Table.Event), 6);
end
