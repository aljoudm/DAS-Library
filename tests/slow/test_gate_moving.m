function tests = test_gate_moving
%TEST_GATE_MOVING  SLOW. Gate for moving events (the static gate in test_step3_gate is unchanged). Rule: runGateMoving.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'toolbox'), fileparts(mfilename('fullpath')));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function testMovingGate(tc)
R = runGateMoving();
verifyGreaterThanOrEqual(tc, R.withinPath, 0.95);
verifyTrue(tc, R.scoresAboveBg, 'an event score is not above the highest background score');
end
