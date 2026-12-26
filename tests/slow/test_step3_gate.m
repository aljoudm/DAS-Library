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

function testFirstEventInCleanSession(tc)
% a new MATLAB process, nothing loaded: the first example (plain source of FirstEvent.mlx) must run
assumeTrue(tc, isempty(getenv('GITHUB_ACTIONS')), 'a second MATLAB process has no licence on the hosted runners');
src = fullfile(tc.TestData.root, '..', 'buildUtilities', 'exampleSources', 'FirstEvent.m');
exe = fullfile(matlabroot, 'bin', 'matlab');
cmd = sprintf('"%s" -batch "addpath(''%s''); set(0,''DefaultFigureVisible'',''off''); run(''%s'')"', exe, fullfile(tc.TestData.root, '..', 'toolbox'), src);
[status, txt] = system(cmd);
verifyEqual(tc, status, 0, txt);
verifySubstring(tc, txt, 'detected');
end
