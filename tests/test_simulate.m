function tests = test_simulate
%TEST_SIMULATE  Step 2 checks: dasim.event, fiber, simulate, process against the original engine and physics.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
root = fileparts(fileparts(mfilename('fullpath')));
tc.TestData.root = root;
tc.TestData.oldPath = addpath(root);
tc.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture('dasim:device:wavelengthNotUpdated'));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

%% ---------------------------------------------------------------- same numbers as the original engine
function testMatchesOriginalEngine(tc)
% Same parameters and seed as the saved original run: L=2000 m, PRF=2000 Hz, 2000 pulses, seed 42,
% events sine/walking/digging/vehicle at 0.2/0.4/0.6/0.8 L, NO position correction.
a = load(fullfile(tc.TestData.root, 'tests', 'reference', 'ref_original_L2000_seed42.mat'));
ref = a.ref;
dev = dasim.device("generic", FiberLength=2000, PulseRate=2000);
ev = [dasim.event("sine", Position=400), dasim.event("walking", Position=800), ...
      dasim.event("digging", Position=1200), dasim.event("vehicle", Position=1600)];
rec = dasim.simulate(dev, ev, Duration=1, Seed=42);
out = dasim.process(rec, PositionCorrection=false);
fprintf('\n   %-10s %-22s %-18s\n', 'event', 'rel. diff dL (norm)', 'max |diff| [nm]');
for i = 1:4
    b = double(ref.ch(i).dL);
    c = double(out.dL(ref.ch(i).idx, :));
    rel = norm(c(:) - b(:)) / norm(b(:));
    fprintf('   %-10s %-22.3e %-18.3e\n', char(ev(i).Type), rel, max(abs(c(:) - b(:)))*1e9);
    verifyLessThan(tc, rel, 1e-6, ['dL differs from the original for ' char(ev(i).Type)]);
    verifyEqual(tc, rec.truth(i).dL, ref.ev(i).dL, 'RelTol', 1e-12, ['waveform differs for ' char(ev(i).Type)]);
    verifyEqual(tc, reshape(out.z(ref.ch(i).idx), [], 1), ref.ch(i).z(:), 'AbsTol', 1e-9);
end
verifyLessThan(tc, norm(double(out.act) - ref.act) / norm(ref.act), 1e-6);
end

%% ---------------------------------------------------------------- physics
function testRestTracePower(tc)
% Fibre at rest, no noise: mean(P / P_theory) over 60 seeds within 5 % of 1 (theory of the original
% test_trace.m: P_bs0*exp(-2 alpha z), first pulse length skipped).
d = dasim.device("generic", FiberLength=4000, PulseRate=2000);
Npc = round(d.Resolution / d.FineSpacing);
keep = ceil(Npc/d.Oversampling) + 1 : d.NumChannels;
theory = d.BackscatterPower0 * exp(-2*d.AlphaPower*d.Z);
r = zeros(60, 1);
for s = 1:60
    rc = dasim.simulate(d, [], Duration=0.001, Seed=s, Noise=false);
    P1 = abs(double(rc.field(:, 1))).^2;
    r(s) = mean(P1(keep)' ./ theory(keep));
end
fprintf('\n   rest trace: mean(P/theory) over 60 seeds = %.4f (single seeds %.3f ... %.3f)\n', mean(r), min(r), max(r));
verifyEqual(tc, mean(r), 1, 'AbsTol', 0.05);
end

function testSineFrequencyAndAmplitude(tc)
% 100 Hz, 30 nm sine, resolution 10 m, gauge 20 m, 20 seeds: frequency 100 Hz, MEDIAN amplitude within 5 %.
d = dasim.device("generic", FiberLength=1000, PulseRate=2000);
e = dasim.event("sine", Position=500, Frequency=100, Amplitude=30e-9);
amp = zeros(20, 1);  fq = zeros(20, 1);
for s = 1:20
    o = dasim.process(dasim.simulate(d, e, Duration=1, Seed=s));
    [~, k] = max(o.act);
    x = double(o.dL(k, :));  x = x - mean(x);  N = numel(x);
    X = abs(fft(x)) / N * 2;  f = (0:N/2) * d.PulseRate / N;
    [amp(s), kf] = max(X(1:N/2+1));  fq(s) = f(kf);
end
fprintf('\n   sine: frequency %s Hz, amplitude median %.2f nm (min %.1f, max %.1f), target 30 nm\n', ...
    mat2str(unique(fq)'), median(amp)*1e9, min(amp)*1e9, max(amp)*1e9);
verifyEqual(tc, fq, 100*ones(20, 1));
verifyEqual(tc, median(amp), 30e-9, 'RelTol', 0.05);
end

function testNoiseHasTheDevicePower(tc)
d = dasim.device("generic", FiberLength=2000, PulseRate=2000);
a = dasim.simulate(d, [], Duration=0.5, Seed=5, Noise=false);
b = dasim.simulate(d, [], Duration=0.5, Seed=5, Noise=true);
n = double(b.field) - double(a.field);
fprintf('\n   noise power / NoisePower = %.4f\n', mean(abs(n(:)).^2) / d.NoisePower);
verifyEqual(tc, mean(abs(n(:)).^2) / d.NoisePower, 1, 'AbsTol', 0.01);
verifyEqual(tc, mean(real(n(:)).^2), mean(imag(n(:)).^2), 'RelTol', 0.02);        % circular
end

function testStartDistanceLowersPower(tc)
% Window far along a long fibre: field scaled by exp(-alpha*d) (power by the round-trip loss), same fibre pattern.
d = dasim.device("generic", FiberLength=1000, PulseRate=2000);
e = dasim.event("walking", Position=500);
r0 = dasim.simulate(d, e, Duration=0.5, Seed=3, Noise=false);
dist = 5000;
r1 = dasim.simulate(d, e, Duration=0.5, Seed=3, Noise=false, StartDistance=dist);
ratio = exp(-d.AlphaPower * dist);
verifyEqual(tc, double(r1.field), double(r0.field)*ratio, 'AbsTol', 1e-5*max(abs(double(r0.field(:)))));
verifyEqual(tc, 10*log10(1/ratio^2), 2*d.Attenuation*dist/1e3, 'RelTol', 1e-9);   % 2 alpha d in dB = round trip
verifyEqual(tc, r1.truth.PositionAlongFiber, 5500);
verifyEqual(tc, r1.truth.Position, 500);
end

function testCustomEventFrequency(tc)
d = dasim.device("generic", FiberLength=1000, PulseRate=2000);
e = dasim.event("custom", Position=400, Width=8, Waveform=@(t) 40e-9*sin(2*pi*40*t));
o = dasim.process(dasim.simulate(d, e, Duration=1, Seed=2));
[~, k] = max(o.act);
x = double(o.dL(k, :));  x = x - mean(x);  N = numel(x);
f = (0:N/2) * d.PulseRate / N;  X = abs(fft(x));  [~, kf] = max(X(1:N/2+1));
verifyEqual(tc, f(kf), 40);
end

function testBackgroundEventLevel(tc)
d = dasim.device("generic", FiberLength=1000, PulseRate=2000);
e = dasim.event("background", Position=500);
r = zeros(20, 1);  inband = zeros(20, 1);
for s = 1:20
    rc = dasim.simulate(d, e, Duration=1, Seed=s, Noise=false);
    x = rc.truth.dL;  r(s) = std(x);
    N = numel(x);  X = abs(fft(x)).^2;  f = (0:N-1)*d.PulseRate/N;  f = min(f, d.PulseRate - f);
    inband(s) = sum(X(f >= 5 & f <= 60)) / sum(X);
end
fprintf('\n   background rms over 20 seeds: mean %.2f nm (target 8), energy inside 5-60 Hz: min %.4f\n', mean(r)*1e9, min(inband));
verifyEqual(tc, mean(r), 8e-9, 'RelTol', 0.10);
verifyGreaterThan(tc, min(inband), 0.999999);
% pulse rate too low for the band: clear error
dlow = dasim.device("generic", FiberLength=1000, PulseRate=100);
verifyError(tc, @() dasim.simulate(dlow, e, Duration=1), 'dasim:internal:pulseRateTooLow');
end

%% ---------------------------------------------------------------- position correction
function testPositionCorrectionStudy(tc)
% Signed error of the position of max activity (window +-60 m around the event), 20 seeds,
% 3 resolutions, rect and gauss pulses, event "sine" and "walking" at 200 m on a 400 m fibre.
% Check (rect, set in advance): |mean error after| <= 0.25*Resolution and smaller than before.
raw = jsondecode(fileread(fullfile(tc.TestData.root, 'profiles', 'generic.json')));
raw.parameters.PulseShape.value = 'gauss';
fg = [tempname '.json'];  cleaner = onCleanup(@() delete(fg));
writelines(string(jsonencode(raw)), fg);
profiles = {"generic", "rect"; string(fg), "gauss"};
warning('off', 'dasim:process:gaussPositionOffset');
restore = onCleanup(@() warning('on', 'dasim:process:gaussPositionOffset'));
nS = 20;  z0 = 200;
fprintf('\n   %-8s %-6s %-5s %-22s %-22s\n', 'event', 'pulse', 'res', 'mean err before (sd)', 'mean err after (sd)');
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
            fprintf('   %-8s %-6s %-5g %7.2f (%5.2f)         %7.2f (%5.2f)\n', evt, profiles{si, 2}, res, mean(eb), std(eb), mean(ea), std(ea));
            if profiles{si, 2} == "rect"
                verifyLessThanOrEqual(tc, abs(mean(ea)), 0.25*res, sprintf('%s rect res %g', evt, res));
                verifyLessThan(tc, abs(mean(ea)), abs(mean(eb)));
            end
        end
    end
end
end

function testGaussPulseWarnsAboutPositionOffset(tc)
raw = jsondecode(fileread(fullfile(tc.TestData.root, 'profiles', 'generic.json')));
raw.parameters.PulseShape.value = 'gauss';
fg = [tempname '.json'];  cleaner = onCleanup(@() delete(fg));
writelines(string(jsonencode(raw)), fg);
dev = dasim.device(string(fg), FiberLength=400, PulseRate=2000, ChannelSpacing=1);
rec = dasim.simulate(dev, [], Duration=0.01, Seed=1);
warning('on', 'dasim:process:gaussPositionOffset');
verifyWarning(tc, @() dasim.process(rec), 'dasim:process:gaussPositionOffset');
verifyWarningFree(tc, @() dasim.process(rec, PositionCorrection=false));
end

%% ---------------------------------------------------------------- try to break it
function testOtherDevicesAndSeeds(tc)
% The three devices of Step 3 and several seeds: sine at 200 m on a 400 m fibre, position within the Step 3 limits.
devs = {dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10, Resolution=5, ChannelSpacing=1, PeakPower=0.2), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=20, Wavelength=1310e-9, Attenuation=0.35)};
limit = [20 15 30];
fprintf('\n   %-8s %-6s %-22s\n', 'device', 'seed', 'position error [m]');
for i = 1:3
    for s = [1 2 3 11]
        o = dasim.process(dasim.simulate(devs{i}, dasim.event("sine", Position=200), Duration=1, Seed=s));
        cand = find(abs(o.z - 200) < 60);  [~, k] = max(o.act(cand));  err = o.z(cand(k)) - 200;
        fprintf('   %-8d %-6d %-22.2f\n', i, s, err);
        verifyTrue(tc, all(isfinite(o.dL(:))));
        verifyLessThanOrEqual(tc, abs(err), limit(i));
    end
end
end

function testEventNearTheFiberEnd(tc)
d = dasim.device("generic", FiberLength=400, PulseRate=2000);
for pos = [397.5 5/2 399]
    w = min(5, 2*(400 - pos));  w = min(w, 2*pos);
    e = dasim.event("walking", Position=pos, Width=w);
    o = dasim.process(dasim.simulate(d, e, Duration=1, Seed=4));
    verifyTrue(tc, all(isfinite(o.dL(:))), sprintf('position %g', pos));
    verifyEqual(tc, size(o.dL, 1), d.NumChannels - d.GaugeSamples);
end
end

function testRestFibreAndManyEvents(tc)
d = dasim.device("generic", FiberLength=1000, PulseRate=2000);
o0 = dasim.process(dasim.simulate(d, [], Duration=0.5, Seed=1));
verifyTrue(tc, all(isfinite(o0.act)));
ev = [dasim.event("walking", Position=200), dasim.event("running", Position=400), dasim.event("digging", Position=600), ...
      dasim.event("climbing", Position=700), dasim.event("animal", Position=800), dasim.event("vehicle", Position=900)];
rec = dasim.simulate(d, ev, Duration=1, Seed=9);
verifyEqual(tc, numel(rec.truth), 6);
verifyEqual(tc, [rec.truth.Position], [200 400 600 700 800 900]);
for i = 1:6, verifyTrue(tc, all(isfinite(rec.truth(i).dL)) && any(rec.truth(i).dL ~= 0), char(rec.truth(i).Type)); end
% the events share one stream: the same list gives the same numbers, another order gives other waveforms
rec2 = dasim.simulate(d, ev, Duration=1, Seed=9);
verifyEqual(tc, rec2.truth(3).dL, rec.truth(3).dL);
rec3 = dasim.simulate(d, ev([3 1 2 4 5 6]), Duration=1, Seed=9);
verifyNotEqual(tc, rec3.truth(1).dL, rec.truth(3).dL);
end

function testReproducibleAndNoSideEffects(tc)
d = dasim.device("generic", FiberLength=1000, PulseRate=2000);
e = dasim.event("walking", Position=300);
s0 = rng;
out = evalc('r1 = dasim.simulate(d, e, Duration=0.5, Seed=7); o1 = dasim.process(r1);');
verifyEmpty(tc, out);                                                   % silent
verifyEqual(tc, rng, s0);                                               % global random stream untouched
r2 = dasim.simulate(d, e, Duration=0.5, Seed=7);
verifyEqual(tc, r1.field, r2.field);                                    % same seed, same numbers
r3 = dasim.simulate(d, e, Duration=0.5, Seed=8);
verifyNotEqual(tc, r1.field, r3.field);
rng(123);  a = rand;  rng(123);
dasim.simulate(d, e, Duration=0.1, Seed=1);
verifyEqual(tc, rand, a);                                               % a user's own stream continues unchanged
out = evalc('dasim.simulate(d, e, Duration=0.1, Seed=1, Verbose=true); dasim.process(r1, Verbose=true);');
verifyNotEmpty(tc, out);                                                % Verbose prints
end

function testInvalidInputs(tc)
d = dasim.device("generic", FiberLength=1000, PulseRate=2000);
e = dasim.event("walking", Position=300);
verifyError(tc, @() dasim.simulate(d, dasim.event("vehicle", Position=1000), Duration=0.1), 'dasim:event:outsideFiber');
verifyError(tc, @() dasim.simulate(d, dasim.event("walking", Position=-5), Duration=0.1), 'dasim:event:outsideFiber');
verifyError(tc, @() dasim.simulate(d, e, Duration=1e5), 'dasim:device:memory');
verifyError(tc, @() dasim.simulate(d, e, Duration=0), 'dasim:simulate:badDuration');
verifyError(tc, @() dasim.simulate(d, e, Duration=-1), 'dasim:simulate:badDuration');
verifyError(tc, @() dasim.simulate(d, e, Seed=-1), 'dasim:simulate:badSeed');
verifyError(tc, @() dasim.simulate(d, e, Seed=1.5), 'dasim:simulate:badSeed');
verifyError(tc, @() dasim.simulate(d, e, Seed=NaN), 'dasim:simulate:badSeed');
verifyError(tc, @() dasim.simulate(d, e, Seed=2^32), 'dasim:simulate:badSeed');
verifyError(tc, @() dasim.simulate(d, e, StartDistance=-1), 'dasim:simulate:badStartDistance');
verifyError(tc, @() dasim.simulate(d, struct('a', 1)), 'dasim:simulate:badEvents');
verifyError(tc, @() dasim.simulate(struct('a', 1), e), 'dasim:simulate:badDevice');
end

function testInvalidEventsAndRecordings(tc)
verifyError(tc, @() dasim.event("teleporting", Position=1), 'dasim:event:unknownType');
verifyError(tc, @() dasim.event("walking"), 'dasim:event:noPosition');
verifyError(tc, @() dasim.event("walking", Position=NaN), 'dasim:event:badValue');
verifyError(tc, @() dasim.event("walking", Position=5, Width=-1), 'dasim:event:badValue');
verifyError(tc, @() dasim.event("walking", Position=5, Frequency=3), 'dasim:event:badValue');
verifyError(tc, @() dasim.event("sine", Position=5, Waveform=1:3), 'dasim:event:badValue');
verifyError(tc, @() dasim.event("custom", Position=5), 'dasim:event:noWaveform');
d = dasim.device("generic", FiberLength=1000, PulseRate=2000);
verifyError(tc, @() dasim.simulate(d, dasim.event("custom", Position=300, Waveform=1:7), Duration=0.5), 'dasim:event:waveformLength');
verifyError(tc, @() dasim.simulate(d, dasim.event("custom", Position=300, Waveform=NaN(1, 1000)), Duration=0.5), 'dasim:event:waveformLength');
verifyError(tc, @() dasim.process(struct('x', 1)), 'dasim:process:badRecording');
% the type name is case-insensitive and the struct is ready for simulate
e = dasim.event("WALKING", Position=300);
verifyEqual(tc, e.Type, "walking");
end

%% ---------------------------------------------------------------- band-pass
function testBandpass(tc)
fs = 2000;  N = 2000;  t = (0:N-1)/fs;
x = sin(2*pi*30*t) + sin(2*pi*300*t) + 0.5;
y = dasim.internal.bandpass(x, fs, [8 200], 2);
verifyEqual(tc, y, sin(2*pi*30*t), 'AbsTol', 1e-10);                      % 30 Hz kept, 300 Hz and the mean removed
verifyEqual(tc, dasim.internal.bandpass(x.', fs, [8 200], 1), y.', 'AbsTol', 1e-12);
M = [x; 2*x];
Y = dasim.internal.bandpass(M, fs, [8 200], 2);
verifyEqual(tc, Y(2, :), 2*y, 'AbsTol', 1e-10);
rs = RandStream('mt19937ar', 'Seed', 1);
w = randn(rs, 1, 2^16);
v = var(dasim.internal.bandpass(w, fs, [5 60], 2));
verifyEqual(tc, v, (60-5)/(fs/2), 'RelTol', 0.05);                         % fraction of the variance kept
verifyError(tc, @() dasim.internal.bandpass(x, 300, [8 200], 2), 'dasim:internal:pulseRateTooLow');
end
