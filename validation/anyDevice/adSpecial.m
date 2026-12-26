function T = adSpecial(resultCsv)
%ADSPECIAL  Silent wrong numbers (rules, B4 cases S1-S4): phase beyond +-pi, vibration above half the pulse rate, gauge length against event width, event outside the detection band.
%   Every case is run noise-free (S1-S3) or noisy (S4); the warnings of simulate/process/detect are recorded. "Silent wrong" = the recovered value is wrong by more than the limit and nothing was said.
rows = {};
dev0 = dasim.device("generic", FiberLength=500, PulseRate=2000, GaugeLength=20, Resolution=10, ChannelSpacing=2);
Maxd = pi / dev0.StrainPhaseFactor;
% S1: elongation against the limit +-pi/k (Width = gauge length, uniform strain, noise-free). Expected recovered peak = amplitude * ratio(gauge,width) = amplitude while amplitude < limit
for k = [0.3 0.9 1.1 1.5 3 10]
    A = k * Maxd * dev0.GaugeLength / (dev0.GaugeSamples * dev0.ChannelSpacing);      % section of 3 gauge lengths: strain A/W, recovered per gauge = A*G/W
    W = 3 * dev0.GaugeLength;  A = k * Maxd * W / dev0.GaugeLength;
    ev = dasim.event("sine", Position=250, Width=W, Frequency=100, Amplitude=A);
    [rec, w1] = adCallCatch(@() dasim.simulate(dev0, ev, Duration=0.5, Seed=11, Noise=false));
    [out, w2] = adCallCatch(@() dasim.process(rec.out));
    expected = k * Maxd;
    mid = abs(out.out.z - 250) <= W / 4;  X = abs(fft(double(out.out.dL(mid, :)), [], 2));  nc = 50;
    got = median(2 * X(:, nc + 1) / size(out.out.dL, 2));
    warned = (w1.id ~= "") || (w2.id ~= "");
    wrong = abs(got - expected) > 0.1 * expected;
    rows(end+1, :) = {"S1 elongation " + k + " x limit", expected, got, warned, w1.id + w2.id, wrong && ~warned}; %#ok<AGROW>
end
% S2: vibration frequency against half the pulse rate (PulseRate 1000 Hz, Nyquist 500 Hz)
dev1 = dasim.device("generic", FiberLength=500, PulseRate=1000, GaugeLength=20, Resolution=10, ChannelSpacing=2);
for f = [300 450 550 700 900 1100]
    ev = dasim.event("sine", Position=250, Width=20, Frequency=f, Amplitude=30e-9);
    [rec, w1] = adCallCatch(@() dasim.simulate(dev1, ev, Duration=1, Seed=11, Noise=false));
    [out, w2] = adCallCatch(@() dasim.process(rec.out));
    [~, ci] = max(max(abs(out.out.dL), [], 2));  X = abs(fft(double(out.out.dL(ci, :))));  [~, kk] = max(X(2:floor(end/2)));
    got = kk * 1 / 1;                                      % bins of 1 Hz (Duration 1 s)
    warned = (w1.id ~= "") || (w2.id ~= "");
    wrong = abs(got - f) > 1;
    rows(end+1, :) = {"S2 vibration " + f + " Hz at 1000 Hz pulse rate", f, got, warned, w1.id + w2.id, wrong && ~warned}; %#ok<AGROW>
end
% S2b: typed event with its own tones at a low pulse rate (digging rings at 120 Hz; pulse rate 150 Hz, Nyquist 75 Hz)
dev2 = dasim.device("generic", FiberLength=500, PulseRate=150, GaugeLength=20, Resolution=10, ChannelSpacing=2);
[rec, w1] = adCallCatch(@() dasim.simulate(dev2, dasim.event("digging", Position=250), Duration=2, Seed=11, Noise=false));
rows(end+1, :) = {"S2b digging (ring 120 Hz) at 150 Hz pulse rate", 120, NaN, w1.id ~= "", w1.id, w1.id == ""}; %#ok<AGROW>
% S3: gauge length against event width (noise-free): recovered peak against the event's total elongation A
for c = [100 20 2; 1 20 2; 50 2 2; 3 100 2]'      % Width, GaugeLength, ChannelSpacing
    W = c(1); G = c(2); dz = c(3);
    d = dasim.device("generic", FiberLength=500, PulseRate=2000, GaugeLength=G, Resolution=max(10, dz), ChannelSpacing=dz);
    A = 30e-9;  ev = dasim.event("sine", Position=250, Width=W, Frequency=100, Amplitude=A);
    [rec, w1] = adCallCatch(@() dasim.simulate(d, ev, Duration=0.5, Seed=11, Noise=false));
    [out, w2] = adCallCatch(@() dasim.process(rec.out));
    o = out.out;  X = abs(fft(double(o.dL), [], 2));  got = max(2 * X(:, 51) / size(o.dL, 2));
    warned = (w1.id ~= "") || (w2.id ~= "");
    rows(end+1, :) = {"S3 width " + W + " m, gauge " + G + " m", A, got, warned, w1.id + w2.id, abs(got - A) > 0.1 * A && ~warned}; %#ok<AGROW>
end
% S4: event outside the detection band (default band 8-200 Hz), noisy, strong event, calibrated threshold
dev3 = dasim.device("generic", FiberLength=400, PulseRate=1000, GaugeLength=20, Resolution=10, ChannelSpacing=2);
cal = dasim.calibrateThreshold(dev3, FalseAlarmRate=0.05, NumRuns=39, Duration=1, SeedStart=900001);
for f = [3 300 450]
    ev = dasim.event("sine", Position=200, Width=20, Frequency=f, Amplitude=100e-9, Coupling=1);
    [rec, ~] = adCallCatch(@() dasim.simulate(dev3, ev, Duration=1, Seed=12));
    o = dasim.process(rec.out);
    [hh, w3] = adCallCatch(@() dasim.detect(o, Threshold=cal.Threshold));
    h = hh.out;
    told = (w3.id ~= "") || (~h.detected);                 % a warning, or the result itself says "not detected"
    rows(end+1, :) = {"S4 100 nm vibration at " + f + " Hz, band 8-200 Hz", 200, h.position, told, w3.id + " detected=" + string(h.detected), abs(h.position - 200) > 30 && ~told}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'Case', 'Input', 'Recovered', 'UserToldByWarningOrFlag', 'WarningId', 'SilentWrong'});
T.Input = double(T.Input);  T.Recovered = double(T.Recovered);
if nargin > 0, writetable(T, resultCsv); end
end
