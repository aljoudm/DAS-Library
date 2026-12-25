classdef test_calibrate < matlab.unittest.TestCase
    % Threshold option of dasim.detect, dasim.calibrateThreshold and the Wilson interval (fast tests).
    % The long false-alarm / detection-rate study is in tests/slow/test_calibrate_study.m.

    methods (TestClassSetup)
        function addRoot(tc)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox');
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(root));
        end
    end

    methods (Test)
        function testDetectedIsEmptyWithoutThreshold(tc)
            out = tc.smallOut(3);
            hit = dasim.detect(out);
            verifyTrue(tc, isempty(hit.detected));
            verifyTrue(tc, isnumeric(hit.detected) && ~islogical(hit.detected), 'must not be a logical value (never true)');
            verifyFalse(tc, isequal(hit.detected, true));
        end

        function testThresholdDecidesDetected(tc)
            out = tc.smallOut(3);
            s = dasim.detect(out).score;
            h1 = dasim.detect(out, Threshold=s*0.99);
            h2 = dasim.detect(out, Threshold=s*1.01);
            verifyTrue(tc, islogical(h1.detected) && h1.detected);
            verifyTrue(tc, islogical(h2.detected) && ~h2.detected);
            verifyEqual(tc, h1.Threshold, s*0.99);
            verifyError(tc, @() dasim.detect(out, Threshold=-1), 'dasim:detect:badThreshold');
            verifyError(tc, @() dasim.detect(out, Threshold=[1 2]), 'dasim:detect:badThreshold');
            verifyError(tc, @() dasim.detect(out, Threshold=NaN), 'dasim:detect:badThreshold');
        end

        function testCalibrateIsTheOrderStatistic(tc)
            dev = tc.smallDevice();
            cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.25, NumRuns=7, Duration=0.5, SeedStart=500);
            verifyEqual(tc, cal.MinRuns, 3);
            verifyEqual(tc, cal.RunsToVerify, 12);
            verifyEqual(tc, numel(cal.Scores), 7);
            s = sort(cal.Scores);
            verifyEqual(tc, cal.Threshold, s(ceil(8*0.75)));            % k = 6
            verifyEqual(tc, cal.Seeds, (500:506)');
            % the same recipe, one run at a time
            rec = dasim.simulate(dev, [], Duration=0.5, Seed=500);
            verifyEqual(tc, cal.Scores(1), dasim.detect(dasim.process(rec)).score);
            % the threshold is above 6 of the 7 calibration scores: 6 of 7 do not alarm
            verifyEqual(tc, nnz(cal.Scores > cal.Threshold), 1);
        end

        function testCalibrateNeedsEnoughRuns(tc)
            dev = tc.smallDevice();
            verifyError(tc, @() dasim.calibrateThreshold(dev), 'dasim:calibrateThreshold:noTarget');
            verifyError(tc, @() dasim.calibrateThreshold(dev, FalseAlarmRate=0), 'dasim:calibrateThreshold:badTarget');
            verifyError(tc, @() dasim.calibrateThreshold(dev, FalseAlarmRate=1.5), 'dasim:calibrateThreshold:badTarget');
            verifyError(tc, @() dasim.calibrateThreshold(dev, FalseAlarmRate=0.01, NumRuns=50, Duration=0.5), 'dasim:calibrateThreshold:tooFewRuns');
            verifyError(tc, @() dasim.calibrateThreshold(dev, FalseAlarmRate=0.5, NumRuns=0, Duration=0.5), 'dasim:calibrateThreshold:badRuns');
            % the message names the number
            try
                dasim.calibrateThreshold(dev, FalseAlarmRate=0.01, NumRuns=50, Duration=0.5);
            catch err
                verifySubstring(tc, err.message, '99');
            end
        end

        function testCalibrateSilentAndNoSideEffects(tc)
            dev = tc.smallDevice();
            rng(11);  before = rand(1, 3);  rng(11);
            txt = evalc('dasim.calibrateThreshold(dev, FalseAlarmRate=0.5, Duration=0.5);');
            verifyEmpty(tc, txt);
            verifyEqual(tc, rand(1, 3), before);
        end

        function testWilsonInterval(tc)
            verifyEqual(tc, dasim.internal.wilson(0, 10), [0, 3.841459/(10+3.841459)], 'AbsTol', 1e-6);
            verifyEqual(tc, dasim.internal.wilson(5, 10), [0.2366, 0.7634], 'AbsTol', 1e-4);
            ci = dasim.internal.wilson(10, 10);
            verifyEqual(tc, ci(2), 1, 'AbsTol', 1e-12);
            verifyLessThan(tc, ci(1), 1);
        end
    end

    methods (Access = private)
        function dev = smallDevice(~)
            dev = dasim.device("generic", FiberLength=100, PulseRate=2000);
        end
        function out = smallOut(tc, seed)
            rec = dasim.simulate(tc.smallDevice(), [], Duration=0.5, Seed=seed);
            out = dasim.process(rec);
        end
    end
end
