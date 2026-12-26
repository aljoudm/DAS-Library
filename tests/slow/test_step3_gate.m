function tests = test_step3_gate
%TEST_STEP3_GATE  SLOW. The Step 3 gate, as written in the plan, and the first example in a clean session.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
root = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'toolbox');
tc.TestData.root = root;
tc.TestData.oldPath = addpath(root, fileparts(mfilename('fullpath')));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function testGate(tc)
% 3 devices x 5 events x 12 seeds: at least 95 % of the runs within the position limit, and every event
% score above the highest background-only score of the same device.
R = runGate();
verifyGreaterThanOrEqual(tc, R.withinFraction, 0.95);
verifyTrue(tc, R.scoresAboveBg, 'an event score is not above the highest background score');
end

function testExample01InCleanSession(tc)
% a new MATLAB process, nothing loaded: the example must run and save its figure
assumeTrue(tc, isempty(getenv('GITHUB_ACTIONS')), 'a second MATLAB process has no licence on the hosted runners');
png = fullfile(tempdir, 'ex01_first_event.png');
if isfile(png), delete(png); end
exe = fullfile(matlabroot, 'bin', 'matlab');
cmd = sprintf('"%s" -batch "cd(''%s''); ex01_first_event"', exe, fullfile(tc.TestData.root, 'examples'));
[status, txt] = system(cmd);
verifyEqual(tc, status, 0, txt);
verifyTrue(tc, isfile(png), 'the example did not save its figure');
info = dir(png);
verifyGreaterThan(tc, info.bytes, 20e3);
end
