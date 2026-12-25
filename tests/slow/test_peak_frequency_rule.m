classdef test_peak_frequency_rule < matlab.unittest.TestCase
    % Data check: a rule that only uses the peak frequency (nearest class median, learned on the training split)
    % must not be able to separate the classes once natural variation is on. About 5 minutes.
    % Bounds were set after the first run (96.3 % before, 49.1 % after, chance 16.7 %), with margin; after the walking range change 46.3 %.
    methods (TestClassSetup)
        function addRoot(tc)
            root = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'toolbox');
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(root));
        end
    end
    methods (Test)
        function testVariationBreaksTheFrequencyShortcut(tc)
            before = peakFrequencyRule(false);
            after  = peakFrequencyRule(true);
            fprintf('\n   peak-frequency rule, 6 intrusion classes, %d held-out windows (chance 16.7 %%): fixed %.1f %%, varied %.1f %%\n', ...
                after.nHeld, 100*before.accuracy, 100*after.accuracy);
            fprintf('   %-9s %-22s %-22s\n', 'class', 'fixed median [q25 q75]', 'varied median [q25 q75]');
            for c = 1:6
                fprintf('   %-9s %6.1f [%5.1f %5.1f]    %6.1f [%5.1f %5.1f]\n', before.classes(c), before.medians(c), before.q25(c), before.q75(c), ...
                    after.medians(c), after.q25(c), after.q75(c));
            end
            verifyGreaterThan(tc, before.accuracy, 0.9);
            verifyLessThan(tc, after.accuracy, 0.7);
            verifyGreaterThan(tc, after.accuracy, 1/6);
        end
    end
end
