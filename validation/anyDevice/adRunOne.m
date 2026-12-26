function R = adRunOne(s)
%ADRUNONE  All checks of validation/ANY_DEVICE_RULES.md for one setting s (a table row). Returns one struct of results (one CSV row).
%   status: "ok" (all checks passed or not applicable), "stopped" (the toolbox stopped with a clear message that the rules predict), "failed".
c = 299792458;
R = struct('ID', s.ID, 'Status', "ok", 'StopId', "", 'StopMsg', "", 'Fail', "", 'Warn', "", 'Note', "");
na = NaN;
for f = ["Size" "Axes" "Finite" "Seed" "Amp" "Freq" "Pos" "Power" "NoisePow" "SnrP" "SnrW" "SnrLevel" "Save" "Dascore" "Plot" "Quiet" "Eval"]
    R.("c" + f) = -1;                                      % -1 not run / not applicable, 1 passed, 0 failed
end
for f = ["FreqV1" "PosV1" "PowerV1"]
    R.("c" + f) = -1;                                      % verdicts under the rules of the first run (amended rules: see ANY_DEVICE_RULES.md, section 7)
end
R.TooShort = 0;  R.ZeroChannels = NaN;
for f = ["AmpRatio" "AmpTol" "AmpLo" "PosErr" "PosLim" "PowSlope" "PowExp" "PowSE" "SnrMeas" "SnrExp" "SnrPDelta" "SnrWDelta" "NoisePowRatio" "FoundNoisy" "ClearNoisy" "ClearWrong" "ClearRatio" "EdgeZone"]
    R.(f) = na;
end
expectStop = adExpectStop(s);
R.ExpectedStop = expectStop;  R.PowInformative = -1;  R.Duration = NaN;  R.Channels = NaN;  R.SnrDev = NaN;  R.EdgeZone = NaN;
%% device
[r, w] = adCallCatch(@() adMakeDev(s));
if ~r.ok
    R.StopId = r.id;  R.StopMsg = r.msg;
    if expectStop ~= "" && startsWith(r.id, "dasim:device:")
        R.Status = "stopped";
        if r.id ~= expectStop, R.Note = "stop differs from predicted " + expectStop; end
    else
        R.Status = "failed";  R.Fail = "device: " + r.id + " (predicted stop: " + expectStop + ")";
    end
    return
end
dev = r.out;
if w.id ~= "", R.Warn = w.id; end
if expectStop ~= ""
    R.Status = "failed";  R.Fail = "no stop although the rules predict " + expectStop;  return
end
Np0 = 2 * round(s.Duration * dev.PulseRate / 2);
dur = s.Duration;
if dev.NumChannels * Np0 > 40e6, dur = max(0.2, 40e6 / (dev.NumChannels * dev.PulseRate)); end
if dev.PulseRate * dur < 40, dur = 40 / dev.PulseRate; end
R.Duration = dur;  R.Channels = dev.NumChannels;  R.SnrDev = dev.SNR;
band = [8 min(200, 0.4 * dev.PulseRate)];
Gs = dev.GaugeSamples;  dz = dev.ChannelSpacing;  L = dev.NumChannels * dz;

%% events of the setting
ev = adEvents(s);
%% S_main: noisy recording with the drawn event(s); size, axes, finite, same seed
seed = 5000 + 10 * s.ID;
[r, w] = adCallCatch(@() dasim.simulate(dev, ev, Duration=dur, Seed=seed));
if w.id ~= "" && R.Warn == "", R.Warn = w.id; end
if ~r.ok
    R.StopId = r.id;  R.StopMsg = r.msg;
    if startsWith(r.id, "dasim:") && any(r.id == ["dasim:device:memory" "dasim:event:outsideFiber" "dasim:simulate:eventOutside"])
        R.Status = "stopped";
    else
        R.Status = "failed";  R.Fail = "simulate: " + r.id + ": " + r.msg;
    end
    return
end
rec = r.out;
R.cFinite = double(all(isfinite(rec.field(:))));
[r2, ~] = adCallCatch(@() dasim.process(rec));
if ~r2.ok, R.Status = "failed"; R.Fail = "process: " + r2.id + ": " + r2.msg; return; end
out = r2.out;
R.cFinite = double(R.cFinite == 1 && all(isfinite(out.dL(:))));
Np = size(rec.field, 2);
okSize = isequal(size(rec.field), [dev.NumChannels Np]) && isequal(size(out.dL), [dev.NumChannels - Gs, Np]) && isa(out.dL, 'single');
R.cSize = double(okSize);
tol = 1e-6;
okAxes = numel(out.z) == size(out.dL, 1) && numel(out.t) == Np && abs(diff(out.z(1:2)) - dz) < tol * dz && abs(out.t(2) - out.t(1) - 1/dev.PulseRate) < tol / dev.PulseRate ...
    && out.fs == dev.PulseRate && abs(rec.z(2) - rec.z(1) - dz) < tol * dz ...
    && abs(dev.Resolution - s.Resolution) < 1e-9 * s.Resolution && abs(dev.GaugeLength - s.GaugeLength) < 1e-12 ...
    && abs(dev.SamplingRate - c / (2 * s.GroupIndex * dz)) < 1e-6 * dev.SamplingRate && dev.NumChannels == floor(s.FiberLength / dz) ...
    && out.z(1) > -dev.Resolution && out.z(end) <= L;
R.cAxes = double(okAxes);
rec2 = dasim.simulate(dev, ev, Duration=dur, Seed=seed);
out2 = dasim.process(rec2);
rec3 = dasim.simulate(dev, ev, Duration=dur, Seed=seed + 10);
R.cSeed = double(isequal(rec.field, rec2.field) && isequal(out.dL, out2.dL) && ~isequal(rec.field, rec3.field));
clear rec2 rec3 out2

%% detection on the noisy recording (information; "clear" events must be at the right position)
hit = [];
R.TooShort = double(size(out.dL, 1) < 17);                  % detect leaves out 8 channels at each end: it needs 17 (dasim:detect:tooFewChannels)
if R.TooShort == 0
    [rd, ~] = adCallCatch(@() dasim.detect(out, Band=band));
    if rd.ok, hit = rd.out; else, R.Status = "failed"; R.Fail = "detect: " + rd.id + ": " + rd.msg; end
end
tr = rec.truth;
if ~isempty(hit)
    [R.FoundNoisy, R.ClearRatio, R.ClearNoisy, R.ClearWrong] = adNoisyEvent(hit, tr, dev, out.z);
    if R.ClearWrong == 1, R.Status = "failed"; R.Fail = strtrim(R.Fail + " clear event at the wrong position (noisy recording)"); end
end

%% plot, checkQuiet, evaluate
R.cPlot = 0;
if R.TooShort, R.cPlot = -1; else, try
    fg = dasim.plotWaterfall(out, hit, Truth=tr, Visible=false);  close(fg);  R.cPlot = 1;
catch e
    R.Fail = strtrim(R.Fail + " plotWaterfall: " + string(e.message));
end, end
R.cQuiet = 0;
try
    q = dasim.checkQuiet({out}, Warn=false);  R.cQuiet = double(isstruct(q) && isfield(q, 'Problems'));
catch e
    R.Fail = strtrim(R.Fail + " checkQuiet: " + string(e.identifier) + " " + string(e.message));
end
R.cEval = 0;
if R.TooShort, R.cEval = -1; else, try
    ee = dasim.evaluate(@(o) dasim.detect(o, Band=band), {out}, {tr(1)}, Threshold=1);
    R.cEval = double(isstruct(ee) && isfield(ee, 'FoundRate'));
catch e
    R.Fail = strtrim(R.Fail + " evaluate: " + string(e.identifier) + " " + string(e.message));
end, end

%% DASCore export and own-format read-back
R = adSaveChecks(R, s, dev, rec, out, ev, dur, seed);
clear rec out

%% noise-free checks: elongation amplitude, frequency, position, power against distance
R = adCleanChecks(R, s, dev, ev, dur, band);

%% SNR checks (peak power, pulse width, level)
R = adSnrChecks(R, s, dev);

%% verdict
cs = ["cSize" "cAxes" "cFinite" "cSeed" "cAmp" "cFreq" "cPos" "cPower" "cNoisePow" "cSnrP" "cSnrW" "cSnrLevel" "cSave" "cDascore" "cPlot" "cQuiet" "cEval"];
bad = cs(arrayfun(@(f) R.(f) == 0, cs));
if ~isempty(bad)
    R.Status = "failed";  R.Fail = strtrim(R.Fail + " " + strjoin(bad, ","));
end
if R.Status == "ok" && R.Fail ~= "", R.Status = "failed"; end
end
