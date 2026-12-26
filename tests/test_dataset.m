classdef test_dataset < matlab.unittest.TestCase
    % dasim.makeDataset and dasim.readDataset: 10 windows per class, read back, labels match the data.

    properties
        Dir
        Dev
        Info
        D
    end

    methods (TestClassSetup)
        function build(tc)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox');
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(root));
            tc.Dir = tempname;  mkdir(tc.Dir);
            tc.addTeardown(@() rmdir(tc.Dir, 's'));
            tc.Dev = dasim.device("generic", FiberLength=300, PulseRate=2000);
            tc.Info = dasim.makeDataset(tc.Dev, fullfile(tc.Dir, 'a.h5'), WindowsPerClass=10, Seed=1);
            tc.D = dasim.readDataset(fullfile(tc.Dir, 'a.h5'));
        end
    end

    methods (Test)
        function testShapeAndAxes(tc)
            D = tc.D;
            verifyEqual(tc, size(D.dL), [80 1000 140]);
            verifyClass(tc, D.dL, 'single');
            verifyEqual(tc, D.fs, 500);
            verifyEqual(tc, numel(D.t), 1000);
            verifyEqual(tc, D.t(2) - D.t(1), 1/500, 'AbsTol', 1e-12);
            verifyEqual(tc, numel(D.z), 140);
            verifyEqual(tc, D.z(2) - D.z(1), tc.Dev.ChannelSpacing, 'AbsTol', 1e-9);
            verifyTrue(tc, all(isfinite(D.dL(:))));
            info = h5info(fullfile(tc.Dir, 'a.h5'));
            names = string({info.Datasets.Name});
            verifyTrue(tc, all(ismember(["dL" "t" "z"], names)));
        end

        function testLabelsTable(tc)
            L = tc.D.labels;
            verifyEqual(tc, height(L), 80);
            need = ["id" "window" "class" "position_m" "source_position_m" "snr_db" "coupling" "start_distance_m" "seed" "profile" "split"];
            verifyTrue(tc, all(ismember(need, string(L.Properties.VariableNames))));
            classes = ["walking" "running" "digging" "climbing" "vehicle" "animal" "background" "rest"];
            for c = classes
                verifyEqual(tc, nnz(L.class == c), 10, char(c));
                % 6 / 2 / 2 per class
                verifyEqual(tc, nnz(L.class == c & L.split == "train"), 6);
                verifyEqual(tc, nnz(L.class == c & L.split == "validation"), 2);
                verifyEqual(tc, nnz(L.class == c & L.split == "test"), 2);
            end
            verifyEqual(tc, L.profile, repmat("generic", 80, 1));
            verifyEqual(tc, numel(unique(L.id)), 80);
            % no true position for background and rest; a position for the six intrusion classes
            nonIntr = L.class == "background" | L.class == "rest";
            verifyTrue(tc, all(isnan(L.position_m(nonIntr))));
            verifyTrue(tc, all(~isnan(L.position_m(~nonIntr))));
            verifyTrue(tc, all(isnan(L.coupling(L.class == "rest"))));
        end

        function testVariationBetweenWindows(tc)
            L = tc.D.labels;
            ev = L(~isnan(L.position_m), :);
            verifyGreaterThan(tc, numel(unique(ev.position_m)), 0.95*height(ev));          % not one position
            verifyGreaterThan(tc, std(ev.position_m), 40);                                 % spread over 40..260 m
            verifyGreaterThanOrEqual(tc, min(ev.position_m), 40);
            verifyLessThanOrEqual(tc, max(ev.position_m), 260);
            verifyGreaterThan(tc, std(ev.coupling), 0.2);
            verifyGreaterThan(tc, std(L.start_distance_m), 2000);
            verifyGreaterThanOrEqual(tc, min(L.start_distance_m), 0);
            verifyLessThanOrEqual(tc, max(L.start_distance_m), 10e3);
            verifyEqual(tc, numel(unique(L.seed)), 80);                                    % a new fibre every window
            % SNR falls with distance along the fibre
            cc = corrcoef(L.start_distance_m, L.snr_db);
            verifyLessThan(tc, cc(1, 2), -0.5);
        end

        function testNoFibreInTwoSplits(tc)
            L = tc.D.labels;
            s = {L.seed(L.split == "train"), L.seed(L.split == "validation"), L.seed(L.split == "test")};
            verifyEmpty(tc, intersect(s{1}, s{2}));
            verifyEmpty(tc, intersect(s{1}, s{3}));
            verifyEmpty(tc, intersect(s{2}, s{3}));
            % the seeds of the streams used (seed .. seed+3) never overlap between windows
            allStreams = L.seed + (0:3);
            verifyEqual(tc, numel(unique(allStreams(:))), numel(allStreams));
        end

        function testLabelsMatchTheData(tc)
            % the labelled position must be where the energy is, and event windows must stand out from rest
            L = tc.D.labels;  D = tc.D;
            score = zeros(80, 1);  err = nan(80, 1);
            for i = 1:80
                out = struct('dL', squeeze(D.dL(i, :, :)).', 'z', D.z(:).', 'fs', D.fs);
                h = dasim.detect(out);
                score(i) = h.score;
                err(i) = h.position - L.position_m(i);
            end
            main = ismember(L.class, ["walking" "running" "digging" "climbing" "vehicle"]);
            fprintf('\n   located within 30 m: %d of %d windows (5 intrusion classes), median score event %.1f, rest %.1f\n', ...
                nnz(abs(err(main)) <= 30), nnz(main), median(score(main)), median(score(L.class == "rest")));
            verifyGreaterThanOrEqual(tc, nnz(abs(err(main)) <= 30) / nnz(main), 0.9);
            verifyGreaterThan(tc, median(score(main)), 2 * median(score(L.class == "rest")));
        end

        function testSameSeedSameArrays(tc)
            dev = tc.Dev;
            f1 = fullfile(tc.Dir, 'r1.h5');  f2 = fullfile(tc.Dir, 'r2.h5');  f3 = fullfile(tc.Dir, 'r3.h5');
            c = ["walking" "rest"];
            dasim.makeDataset(dev, f1, WindowsPerClass=3, Seed=7, Classes=c);
            dasim.makeDataset(dev, f2, WindowsPerClass=3, Seed=7, Classes=c);
            dasim.makeDataset(dev, f3, WindowsPerClass=3, Seed=8, Classes=c);
            a = dasim.readDataset(f1);  b = dasim.readDataset(f2);  d = dasim.readDataset(f3);
            verifyEqual(tc, a.dL, b.dL);
            verifyEqual(tc, a.labels, b.labels);
            verifyNotEqual(tc, a.dL, d.dL);
            verifyNotEqual(tc, a.labels.position_m, d.labels.position_m);
        end

        function testWaveformVariationIsDrawnAndSaved(tc)
            L = tc.D.labels;
            cols = ["step_interval_s" "ring_hz" "decay_s" "sway_hz" "vehicle_speed_ms" "engine_hz" "spectral_slope"];
            verifyTrue(tc, all(ismember(cols, string(L.Properties.VariableNames))));
            names = ["StepInterval" "RingFrequency" "DecayTime" "SwayFrequency" "VehicleSpeed" "EngineFrequency" "SpectralSlope"];
            for cls = ["walking" "running" "digging" "climbing" "vehicle" "animal"]
                P = dasim.internal.eventParams(cls);
                rows = L.class == cls;
                for j = 1:numel(cols)
                    v = L.(cols(j))(rows);
                    % the moving vehicle (default) has no pass envelope, so vehicle_speed_ms is empty for it
                    if any(names(j) == P.Names) && ~(cls == "vehicle" && names(j) == "VehicleSpeed")
                        r = P.Range.(names(j));
                        verifyGreaterThanOrEqual(tc, min(v), r(1), sprintf('%s %s', cls, names(j)));
                        verifyLessThanOrEqual(tc, max(v), r(2), sprintf('%s %s', cls, names(j)));
                        verifyGreaterThan(tc, numel(unique(v)), 8);                % really varying
                    else
                        verifyTrue(tc, all(isnan(v)));
                    end
                end
            end
            verifyTrue(tc, all(isnan(L.ring_hz(L.class == "rest" | L.class == "background"))));
        end

        function testMovingSources(tc)
            L = tc.D.labels;
            for cls = ["walking" "running" "vehicle"]
                r = dasim.internal.speedRange(cls);
                v = L.speed_ms(L.class == cls);  dr = L.direction(L.class == cls);
                verifyTrue(tc, all(v >= r(1) & v <= r(2)), char(cls));
                verifyGreaterThan(tc, numel(unique(v)), 8);
                verifyTrue(tc, all(abs(dr) == 1) && any(dr == 1) && any(dr == -1), char(cls));
            end
            for cls = ["digging" "climbing" "animal"]
                verifyTrue(tc, all(L.speed_ms(L.class == cls) == 0), char(cls));
                verifyTrue(tc, all(isnan(L.direction(L.class == cls))));
            end
            verifyTrue(tc, all(isnan(L.speed_ms(L.class == "rest" | L.class == "background"))));
            % Moving=false: same waveform draws as before, no speed
            f = fullfile(tc.Dir, 'still.h5');
            dasim.makeDataset(tc.Dev, f, WindowsPerClass=3, Classes=["walking" "vehicle"], Moving=false, Seed=4);
            S = dasim.readDataset(f).labels;
            verifyTrue(tc, all(S.speed_ms == 0));
            verifyTrue(tc, all(isnan(S.spectral_slope)) && all(~isnan(S.vehicle_speed_ms(S.class == "vehicle"))));
            f2 = fullfile(tc.Dir, 'moves.h5');
            dasim.makeDataset(tc.Dev, f2, WindowsPerClass=3, Classes=["walking" "vehicle"], Moving=true, Seed=4);
            M = dasim.readDataset(f2).labels;
            w = S.class == "walking";                                    % the walking parameters are the same with and without speed
            verifyEqual(tc, M.ring_hz(w), S.ring_hz(w));
            verifyEqual(tc, M.position_m, S.position_m);
        end

        function testVariationOffUsesTheOriginalValues(tc)
            f = fullfile(tc.Dir, 'novar.h5');
            dasim.makeDataset(tc.Dev, f, WindowsPerClass=3, Classes=["walking" "vehicle"], Variation=false, Moving=false);
            L = dasim.readDataset(f).labels;
            verifyEqual(tc, L.ring_hz(L.class == "walking"), repmat(30, 3, 1));
            verifyEqual(tc, L.step_interval_s(L.class == "walking"), repmat(1/1.8, 3, 1), 'RelTol', 1e-12);   % CSV keeps 15 digits
            verifyEqual(tc, L.engine_hz(L.class == "vehicle"), repmat(25, 3, 1));
            verifyEqual(tc, L.vehicle_speed_ms(L.class == "vehicle"), repmat(20, 3, 1));
        end

        function testInvalidInputsAndSideEffects(tc)
            dev = tc.Dev;  f = fullfile(tc.Dir, 'x.h5');
            verifyError(tc, @() dasim.makeDataset(dev, f, WindowsPerClass=2), 'dasim:makeDataset:tooFewWindows');
            verifyError(tc, @() dasim.makeDataset(dev, f, Classes="tank"), 'dasim:makeDataset:badClass');
            verifyError(tc, @() dasim.makeDataset(dev, f, Split=[0.5 0.5 0.5]), 'dasim:makeDataset:badSplit');
            verifyError(tc, @() dasim.makeDataset(dasim.device("generic", FiberLength=60, PulseRate=2000), f), 'dasim:makeDataset:windowTooShort');
            verifyError(tc, @() dasim.readDataset(fullfile(tc.Dir, 'nothing.h5')), 'dasim:readDataset:noFile');
            rng(5);  before = rand(1, 3);  rng(5);
            txt = evalc('dasim.makeDataset(dev, fullfile(tc.Dir, ''q.h5''), WindowsPerClass=3, Classes="rest");');
            verifyEmpty(tc, txt);
            verifyEqual(tc, rand(1, 3), before);
        end
    end
end
