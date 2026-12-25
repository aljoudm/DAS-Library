classdef test_moving < matlab.unittest.TestCase
    % Moving events: Speed = 0 is the old result, the path, steps at their own positions, the broadband vehicle, leaving the fibre.
    properties
        Dev
        OldPath
    end
    methods (TestClassSetup)
        function setup(tc)
            tc.OldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
            tc.Dev = dasim.device("generic", FiberLength=150, PulseRate=2000);
        end
    end
    methods (TestClassTeardown)
        function restore(tc)
            path(tc.OldPath);
        end
    end
    methods (Test)
        function testSpeedZeroIsBitIdentical(tc)
            for type = ["walking" "running" "vehicle" "sine"]
                a = dasim.simulate(tc.Dev, dasim.event(type, Position=75), Duration=2, Seed=5);
                b = dasim.simulate(tc.Dev, dasim.event(type, Position=75, Speed=0, Direction=-1), Duration=2, Seed=5);
                verifyEqual(tc, b.field, a.field, char(type));
                verifyEqual(tc, b.truth.dL, a.truth.dL);
                verifyTrue(tc, all(b.truth.Path == 75) && all(b.truth.OnFiber));
            end
            % the old vehicle: "vehicle" with Speed 0 equals "vehicle_static"
            a = dasim.simulate(tc.Dev, dasim.event("vehicle", Position=75), Duration=2, Seed=5);
            b = dasim.simulate(tc.Dev, dasim.event("vehicle_static", Position=75), Duration=2, Seed=5);
            verifyEqual(tc, b.truth.dL, a.truth.dL);
            verifyEqual(tc, b.field, a.field);
        end

        function testPathEquation(tc)
            e = dasim.event("vehicle", Position=75, Speed=10, Direction=-1);
            r = dasim.simulate(tc.Dev, e, Duration=4, Seed=2);
            verifyEqual(tc, r.truth.Path, 75 - 10*(r.t - 2), 'AbsTol', 1e-9);
            verifyEqual(tc, r.truth.Speed, 10);  verifyEqual(tc, r.truth.Direction, -1);
            verifyEqual(tc, e.Width, 4);                                    % moving vehicle default width
            verifyEqual(tc, dasim.event("vehicle", Position=75).Width, 30); % the old one is unchanged
        end

        function testEveryStepAtItsOwnPosition(tc)
            e = dasim.event("walking", Position=75, Speed=4);        % fast, so that the first and the last step are further apart than the 20 m gauge
            r = dasim.simulate(tc.Dev, e, Duration=8, Seed=3, Noise=false);
            tr = r.truth;
            verifyEqual(tc, tr.StepPositions, 75 + 4*(tr.StepTimes - 4), 'AbsTol', 1e-9);
            verifyGreaterThan(tc, numel(tr.StepTimes), 10);
            verifyEqual(tc, mean(diff(tr.StepPositions)) / mean(diff(tr.StepTimes)), 4, 'AbsTol', 0.3);   % stride = Speed*StepInterval
            % the waveform is the same as that of the walker who stays: only the positions differ
            s0 = dasim.simulate(tc.Dev, dasim.event("walking", Position=75), Duration=8, Seed=3, Noise=false);
            verifyEqual(tc, tr.dL, s0.truth.dL);
            % first and last step are seen at different places; one waveform is not slid: the elongation at a step's own position
            % shows that step, a step 20 m away does not
            o = dasim.process(r, PositionCorrection=false);
            fs = o.fs;  j = 2;  k = numel(tr.StepTimes) - 1;
            [~, cj] = min(abs(o.z - tr.StepPositions(j)));  [~, ck] = min(abs(o.z - tr.StepPositions(k)));
            w = @(c, tt) double(o.dL(c, max(1, round((tt + 0.02)*fs)):round((tt + 0.12)*fs)));
            verifyGreaterThan(tc, rms(w(cj, tr.StepTimes(j))), 3 * rms(w(ck, tr.StepTimes(j))));
            verifyGreaterThan(tc, rms(w(ck, tr.StepTimes(k))), 3 * rms(w(cj, tr.StepTimes(k))));
        end

        function testPassageTimeFollowsSpeed(tc)
            % T_pass ~ (Width + Gauge)/Speed: twice the speed, half the time at a channel (steady 50 Hz source, so the envelope is the passage)
            tp = zeros(1, 2);  v = [6 12];
            for i = 1:2
                e = dasim.event("sine", Position=75, Speed=v(i), Frequency=50, Amplitude=30e-9, Width=4);
                r = dasim.simulate(tc.Dev, e, Duration=8, Seed=4, Noise=false);
                o = dasim.process(r, PositionCorrection=false);
                [~, c] = min(abs(o.z - 75));
                x = movmean(double(o.dL(c, :)).^2, 200);
                tp(i) = nnz(x > max(x)/2) / o.fs;
            end
            fprintf('\n   passage time at the centre channel: %.2f s at 6 m/s, %.2f s at 12 m/s (ratio %.2f)\n', tp(1), tp(2), tp(1)/tp(2));
            verifyEqual(tc, tp(1) / tp(2), 2, 'RelTol', 0.25);
            % (Width + Gauge)/Speed for the half-height width of the triangle-like response is about Gauge/2 + Width/2... within a factor 2
            verifyEqual(tc, tp(2), (4 + tc.Dev.GaugeLength) / 12 / 2, 'RelTol', 0.5);
        end

        function testVehicleSpectrumFallsWithFrequency(tc)
            P = struct('SpectralSlope', 3, 'EngineFrequency', 30);
            r = dasim.simulate(tc.Dev, dasim.event("vehicle", Position=75, Speed=10, Params=P), Duration=8, Seed=6, Noise=false);
            x = r.truth.dL;  X = abs(fft(x)).^2;  f = (0:numel(x)-1) * 2000 / numel(x);
            m = f >= 70 & f <= 300;                      % well above the maximum (30 Hz): power ~ f^-SpectralSlope
            c = polyfit(log10(f(m)), log10(movmean(X(m), 9)), 1);
            verifyEqual(tc, c(1), -3, 'AbsTol', 0.6);
            verifyGreaterThan(tc, max(X(abs(f - 30) < 1)), 3 * median(X(abs(f - 30) < 6)));
            verifyLessThan(tc, max(abs(x)), pi / r.dev.StrainPhaseFactor);   % inside the unwrapping range
        end

        function testLeavingTheFibre(tc)
            e = dasim.event("vehicle", Position=140, Speed=20);
            r = dasim.simulate(tc.Dev, e, Duration=4, Seed=5);
            verifyTrue(tc, any(r.truth.OnFiber) && any(~r.truth.OnFiber));
            verifyTrue(tc, all(isfinite(r.field(:))));
            o = dasim.process(r);  h = dasim.detect(o);
            c = dasim.comparePath(h, r.truth);
            verifyTrue(tc, c.InsidePathRange);
            verifyEqual(tc, c.DistanceToPath, 0);
            % walker leaving the end: no error
            r2 = dasim.simulate(tc.Dev, dasim.event("walking", Position=146, Speed=1.8), Duration=8, Seed=5);
            verifyTrue(tc, any(~r2.truth.OnFiber));
            % never on the fibre: error
            verifyError(tc, @() dasim.simulate(tc.Dev, dasim.event("vehicle", Position=1000, Speed=1), Duration=1), 'dasim:event:outsideFiber');
        end

        function testDetectIsOnThePath(tc)
            e = dasim.event("vehicle", Position=75, Speed=14, Direction=1);
            r = dasim.simulate(tc.Dev, e, Duration=6, Seed=8);
            o = dasim.process(r);  h = dasim.detect(o);
            c = dasim.comparePath(h, r.truth);
            fprintf('\n   moving vehicle: detected %.1f m, path %.1f..%.1f m, distance to path %.1f m, to mid-recording position %.1f m\n', ...
                c.HitPosition, c.PathRange(1), c.PathRange(2), c.DistanceToPath, c.DistanceToPosition);
            verifyTrue(tc, c.InsidePathRange);
            verifyLessThan(tc, c.DistanceToPath + 1e-9, 1);
            % a static event: the three distances are the ordinary position error
            r0 = dasim.simulate(tc.Dev, dasim.event("walking", Position=75), Duration=2, Seed=1);
            c0 = dasim.comparePath(dasim.detect(dasim.process(r0)), r0.truth);
            verifyEqual(tc, c0.DistanceToPosition, c0.DistanceToMeanPath, 'AbsTol', 1e-9);
            verifyLessThan(tc, c0.DistanceToPosition, 8);
            % the figure draws the path without error
            txt = evalc('fig = dasim.plotWaterfall(o, h, Truth=r.truth, Visible=false); close(fig);'); %#ok<NASGU>
        end

        function testInvalidInputs(tc)
            verifyError(tc, @() dasim.event("digging", Position=50, Speed=1), 'dasim:event:notMovable');
            verifyError(tc, @() dasim.event("climbing", Position=50, Speed=1), 'dasim:event:notMovable');
            verifyError(tc, @() dasim.event("vehicle_static", Position=50, Speed=1), 'dasim:event:notMovable');
            verifyError(tc, @() dasim.event("walking", Position=50, Speed=-1), 'dasim:event:badValue');
            verifyError(tc, @() dasim.event("walking", Position=50, Speed=NaN), 'dasim:event:badValue');
            verifyError(tc, @() dasim.event("walking", Position=50, Direction=2), 'dasim:event:badValue');
        end
    end
end
