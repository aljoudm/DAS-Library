classdef test_calibrate_study < matlab.unittest.TestCase
    % Calibrate on one set of seeds, test on different seeds (slow, several minutes).
    %   device: generic, 400 m, 2000 Hz, Duration 2 s, StartDistance 0, false-alarm target 5 % per recording
    %   calibration: seeds 100001.. (199 background runs; the minimum for 5 % is 19)
    %   false alarms: 300 NEW background runs, seeds 200001..  (3/0.05 = 60 are the minimum to verify)
    %   detections: 60 runs for each of 6 event types, seeds 300001.., position uniform 40..360 m, coupling
    %               log-normal (mean 1, sigma 0.4), a detection counts only if the position is within 30 m
    % Bounds set before the first run: the 95 % interval of the false-alarm rate must not lie entirely
    % above the target; the 95 % interval of the pooled detection rate of the five main events (walking,
    % running, digging, climbing, vehicle) must lie above 80 %.

    methods (TestClassSetup)
        function addRoot(tc)
            root = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'toolbox');
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(root));
        end
    end

    methods (Test)
        function testFalseAlarmAndDetectionRate(tc)
            p = 0.05;
            dev = dasim.device("generic", FiberLength=400, PulseRate=2000);
            cal = dasim.calibrateThreshold(dev, FalseAlarmRate=p, NumRuns=199, Duration=2, SeedStart=100001);

            nBg = 300;  fa = 0;
            for i = 1:nBg
                rec = dasim.simulate(dev, [], Duration=2, Seed=200000 + i);
                hit = dasim.detect(dasim.process(rec), Threshold=cal.Threshold);
                fa = fa + hit.detected;
            end
            ciFa = dasim.internal.wilson(fa, nBg);
            fprintf('\n   threshold %.2f from %d calibration runs (target %.2f per recording; minimum %d runs, verifying needs about %d)\n', ...
                cal.Threshold, cal.NumRuns, p, cal.MinRuns, cal.RunsToVerify);
            fprintf('   false alarms on %d new background runs: %d = %.1f %%  (95 %% interval %.1f-%.1f %%)\n', nBg, fa, 100*fa/nBg, 100*ciFa);

            types = ["walking" "running" "digging" "climbing" "vehicle" "animal"];
            nEv = 60;  det = zeros(1, numel(types));  loc = det;
            fprintf('   %-9s %-26s %-26s\n', 'event', 'detected (95 % interval)', 'detected AND within 30 m');
            for k = 1:numel(types)
                s = RandStream('mt19937ar', 'Seed', 900 + k);
                for i = 1:nEv
                    pos = 40 + 320*rand(s);  coup = exp(0.4*randn(s) - 0.08);
                    rec = dasim.simulate(dev, dasim.event(types(k), Position=pos, Coupling=coup), ...
                        Duration=2, Seed=300000 + 1000*k + i);
                    hit = dasim.detect(dasim.process(rec), Threshold=cal.Threshold);
                    det(k) = det(k) + hit.detected;
                    loc(k) = loc(k) + (hit.detected && abs(hit.position - pos) <= 30);
                end
                c1 = dasim.internal.wilson(det(k), nEv);  c2 = dasim.internal.wilson(loc(k), nEv);
                fprintf('   %-9s %2d/%d = %5.1f %% (%4.1f-%5.1f)    %2d/%d = %5.1f %% (%4.1f-%5.1f)\n', types(k), ...
                    det(k), nEv, 100*det(k)/nEv, 100*c1, loc(k), nEv, 100*loc(k)/nEv, 100*c2);
            end
            main = 1:5;
            ciMain = dasim.internal.wilson(sum(loc(main)), nEv*numel(main));
            fprintf('   five main events pooled, detected and located: %d/%d = %.1f %% (95 %% interval %.1f-%.1f %%)\n', ...
                sum(loc(main)), nEv*numel(main), 100*sum(loc(main))/(nEv*numel(main)), 100*ciMain);

            verifyLessThanOrEqual(tc, ciFa(1), p, 'false-alarm interval lies entirely above the target');
            verifyGreaterThan(tc, ciMain(1), 0.8, 'pooled detection rate');
        end
    end
end
