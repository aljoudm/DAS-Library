function tests = test_position_study
%TEST_POSITION_STUDY  SLOW (about 3 minutes). Signed position error before and after the position correction.
%   Event "sine" and "walking" at 200 m on a 400 m fibre, 20 seeds, resolutions 5/10/20 m, rect and gauss
%   pulses. Error = position of maximum activity (window +-60 m around the event) minus the true position.
%   Check, set before the numbers were seen: |mean error after| <= 0.25 * Resolution and smaller than before.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
root = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'toolbox');
tc.TestData.root = root;
tc.TestData.oldPath = addpath(root);
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function testPositionCorrectionStudy(tc)
raw = jsondecode(fileread(fullfile(tc.TestData.root, 'profiles', 'generic.json')));
raw.parameters.PulseShape.value = 'gauss';
fg = [tempname '.json'];  cleaner = onCleanup(@() delete(fg));
writelines(string(jsonencode(raw)), fg);
profiles = {"generic", "rect"; string(fg), "gauss"};
nS = 20;  z0 = 200;
fprintf('\n   %-8s %-6s %-4s %-12s %-22s %-22s\n', 'event', 'pulse', 'res', 'shift [m]', 'mean err before (sd)', 'mean err after (sd)');
for evt = ["sine", "walking"]
    for si = 1:2
        for res = [5 10 20]
            dev = dasim.device(profiles{si, 1}, FiberLength=400, PulseRate=2000, ChannelSpacing=1, Resolution=res);
            e = dasim.event(evt, Position=z0);
            eb = zeros(nS, 1);  ea = eb;
            for s = 1:nS
                o = dasim.process(dasim.simulate(dev, e, Duration=1, Seed=s));
                cand = find(abs(o.z - z0) < 60);
                [~, k] = max(o.act(cand));  k = cand(k);
                eb(s) = o.zUncorrected(k) - z0;
                ea(s) = o.z(k) - z0;
            end
            fprintf('   %-8s %-6s %-4g %-12.2f %7.2f (%5.2f)         %7.2f (%5.2f)\n', evt, profiles{si, 2}, res, o.PositionShift, ...
                mean(eb), std(eb), mean(ea), std(ea));
            verifyLessThanOrEqual(tc, abs(mean(ea)), 0.25*res, sprintf('%s %s res %g', evt, profiles{si, 2}, res));
            verifyLessThan(tc, abs(mean(ea)), abs(mean(eb)), sprintf('%s %s res %g', evt, profiles{si, 2}, res));
        end
    end
end
end
