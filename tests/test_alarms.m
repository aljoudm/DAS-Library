function tests = test_alarms
%TEST_ALARMS  dasim.detect(Alarms=true): a list of places, off by default, two separated events are both listed, local contrast, clear errors, same seed same list.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
dev = dasim.device("generic", FiberLength=500, PulseRate=1000);
ev = [dasim.event("running", Position=120, Coupling=2), dasim.event("digging", Position=360, Coupling=2)];
tc.TestData.out = dasim.process(dasim.simulate(dev, ev, Duration=3, Seed=21));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function testOffByDefault(tc)
h = dasim.detect(tc.TestData.out, BlockSeconds=0.5);
tc.verifyTrue(isscalar(h) && isscalar(h.position));
end

function testTwoEventsListed(tc)
h = dasim.detect(tc.TestData.out, BlockSeconds=0.5, Alarms=true, MaxAlarms=4, MinSeparation=20);
tc.verifyGreaterThanOrEqual(numel(h), 2);
tc.verifyTrue(issorted([h.score], 'descend'));
tc.verifyLessThan(min(abs([h.position] - 120)), 15);
tc.verifyLessThan(min(abs([h.position] - 360)), 15);
tc.verifyEqual([h.rank], 1:numel(h));
tc.verifyTrue(all([h.time] > 0 & [h.time] < 3));
end

function testThresholdLimitsList(tc)
h = dasim.detect(tc.TestData.out, BlockSeconds=0.5, Alarms=true, Threshold=1e6);
tc.verifyEmpty(h);
hi = dasim.detect(tc.TestData.out, BlockSeconds=0.5, Alarms=true, Threshold=1.5);
tc.verifyGreaterThanOrEqual(numel(hi), 1);
end

function testSeparation(tc)
h = dasim.detect(tc.TestData.out, BlockSeconds=0.5, Alarms=true, MaxAlarms=20, MinSeparation=30);
for i = 1:numel(h), for j = i+1:numel(h)
    if max(h(i).BlockRange(1), h(j).BlockRange(1)) <= min(h(i).BlockRange(2), h(j).BlockRange(2)) + 1
        tc.verifyGreaterThanOrEqual(abs(h(i).position - h(j).position), 29);
    end
end, end
end

function testLoudChannelDoesNotHideOthers(tc)
o = tc.TestData.out;  o.dL(100, :) = o.dL(100, :) * 200;                     % one very loud channel
h = dasim.detect(o, BlockSeconds=0.5, Alarms=true, MaxAlarms=6, MinSeparation=20);
tc.verifyLessThan(min(abs([h.position] - 120)), 15);
tc.verifyLessThan(min(abs([h.position] - 360)), 15);
end

function testSameInputSameList(tc)
a = dasim.detect(tc.TestData.out, BlockSeconds=0.5, Alarms=true, MaxAlarms=5);
b = dasim.detect(tc.TestData.out, BlockSeconds=0.5, Alarms=true, MaxAlarms=5);
tc.verifyEqual([a.position], [b.position]);  tc.verifyEqual([a.score], [b.score]);
end

function testErrors(tc)
tc.verifyError(@() dasim.detect(tc.TestData.out, Alarms=true), 'dasim:detect:alarmsNeedBlocks');
tc.verifyError(@() dasim.detect(tc.TestData.out, BlockSeconds=0.5, Alarms=true, Threshold=[1 2]), 'dasim:detect:badThreshold');
end
