function T = adInvalid(resultCsv)
%ADINVALID  60 invalid or impossible inputs (rules, B4). Each runs a short chain (device, event, simulate, process, detect, ... as far as the case needs) and is classified:
%   STOP (dasim id)     an error whose identifier starts with "dasim:" (a message written for the toolbox)
%   STOP (MATLAB id)    any other error (for example from an arguments block)
%   WARN                no error, a warning
%   SILENT              no error and no warning: a result was returned
%   Each case lists a short description, the message, and the class of the mistake. The quality of the message (what is wrong, what to do) is judged by reading (ANY_DEVICE_RESULTS.md).
D = {};
base = @() dasim.device("generic", FiberLength=500, PulseRate=2000, GaugeLength=20, Resolution=10, ChannelSpacing=2);
ev0 = @() dasim.event("walking", Position=250);
chain = @(dev, ev) dasim.process(dasim.simulate(dev, ev, Duration=0.2, Seed=1));
C = {
 "FiberLength negative", "sign", @() chain(dasim.device("generic", FiberLength=-500, PulseRate=2000), ev0())
 "FiberLength 0.5 (km meant, metres given)", "unit", @() chain(dasim.device("generic", FiberLength=0.5, PulseRate=2000), ev0())
 "FiberLength 5e8 (mm given as m)", "unit", @() chain(dasim.device("generic", FiberLength=5e8), ev0())
 "Wavelength 1550 (nm given as m)", "unit", @() chain(dasim.device("generic", Wavelength=1550, FiberLength=500, PulseRate=2000), ev0())
 "Wavelength 1.55e-3 (mm)", "unit", @() chain(dasim.device("generic", Wavelength=1.55e-3, FiberLength=500, PulseRate=2000), ev0())
 "Attenuation 200 (dB/km x 1000)", "unit", @() chain(dasim.device("generic", Attenuation=200, FiberLength=500, PulseRate=2000), ev0())
 "Attenuation negative", "sign", @() chain(dasim.device("generic", Attenuation=-0.2, FiberLength=500, PulseRate=2000), ev0())
 "GroupIndex 1468 (x 1000)", "unit", @() chain(dasim.device("generic", GroupIndex=1468, FiberLength=500, PulseRate=2000), ev0())
 "GroupIndex 0.5 (light faster than in vacuum)", "impossible", @() chain(dasim.device("generic", GroupIndex=0.5, FiberLength=500, PulseRate=2000), ev0())
 "PeakPower 100 W (mW meant)", "unit", @() chain(dasim.device("generic", PeakPower=100, FiberLength=500, PulseRate=2000), ev0())
 "PeakPower negative", "sign", @() chain(dasim.device("generic", PeakPower=-1, FiberLength=500, PulseRate=2000), ev0())
 "Resolution 10000 (mm given as m)", "unit", @() chain(dasim.device("generic", Resolution=10000, FiberLength=500, PulseRate=2000), ev0())
 "Resolution as text", "type", @() chain(dasim.device("generic", Resolution="10", FiberLength=500, PulseRate=2000), ev0())
 "ChannelSpacing 0.002 (km given as m)", "unit", @() chain(dasim.device("generic", ChannelSpacing=0.002, Resolution=10, FiberLength=500, PulseRate=2000), ev0())
 "PulseRate 2e6 (Hz, kHz meant x 1000)", "unit", @() chain(dasim.device("generic", PulseRate=2e6, FiberLength=500), ev0())
 "PulseRate negative", "sign", @() chain(dasim.device("generic", PulseRate=-100, FiberLength=500), ev0())
 "PulseRate above c/(2nL) for 20 km fibre", "impossible", @() chain(dasim.device("generic", FiberLength=20000, PulseRate=20000), dasim.event("walking", Position=10000))
 "GaugeLength 20000 (mm given as m)", "unit", @() chain(dasim.device("generic", GaugeLength=20000, FiberLength=500, PulseRate=2000), ev0())
 "GaugeLength zero", "sign", @() chain(dasim.device("generic", GaugeLength=0, FiberLength=500, PulseRate=2000), ev0())
 "GaugeLength shorter than one channel", "impossible", @() chain(dasim.device("generic", GaugeLength=0.5, FiberLength=500, PulseRate=2000), ev0())
 "Resolution shorter than channel spacing", "impossible", @() chain(dasim.device("generic", Resolution=1, ChannelSpacing=2, FiberLength=500, PulseRate=2000), ev0())
 "SNR as text", "type", @() chain(dasim.device("generic", SNR="high", FiberLength=500, PulseRate=2000), ev0())
 "NoisePower negative", "sign", @() chain(dasim.device("generic", NoisePower=-1e-10, FiberLength=500, PulseRate=2000), ev0())
 "FiberLength as a vector", "type", @() chain(dasim.device("generic", FiberLength=[500 600], PulseRate=2000), ev0())
 "FiberLength NaN", "type", @() chain(dasim.device("generic", FiberLength=NaN, PulseRate=2000), ev0())
 "PulseWidth and Resolution both given", "contradiction", @() chain(dasim.device("generic", PulseWidth=1e-7, Resolution=10, FiberLength=500, PulseRate=2000), ev0())
 "unknown profile name", "type", @() chain(dasim.device("nosuchdevice", FiberLength=500, PulseRate=2000), ev0())
 "event type misspelt", "type", @() chain(base(), dasim.event("walkin", Position=250))
 "event Position negative", "sign", @() chain(base(), dasim.event("walking", Position=-20))
 "event Position 5000 on a 500 m fibre", "impossible", @() chain(base(), dasim.event("walking", Position=5000))
 "event Position as text", "type", @() chain(base(), dasim.event("walking", Position="middle"))
 "event Position 0.25 (km meant, metres given)", "unit", @() chain(base(), dasim.event("walking", Position=0.25))
 "event Width zero", "sign", @() chain(base(), dasim.event("walking", Position=250, Width=0))
 "event Width negative", "sign", @() chain(base(), dasim.event("walking", Position=250, Width=-5))
 "event Width 5000 (mm given as m)", "unit", @() chain(base(), dasim.event("walking", Position=250, Width=5000))
 "event Coupling negative", "sign", @() chain(base(), dasim.event("walking", Position=250, Coupling=-1))
 "event Speed negative", "sign", @() chain(base(), dasim.event("walking", Position=250, Speed=-2))
 "event Direction 2", "type", @() chain(base(), dasim.event("walking", Position=250, Speed=1, Direction=2))
 "digging with Speed 3", "contradiction", @() chain(base(), dasim.event("digging", Position=250, Speed=3))
 "sine Frequency negative", "sign", @() chain(base(), dasim.event("sine", Position=250, Frequency=-10))
 "sine Frequency 5000 Hz at 2000 Hz pulse rate", "impossible", @() chain(base(), dasim.event("sine", Position=250, Frequency=5000))
 "sine Amplitude 30 (m, nm meant)", "unit", @() chain(base(), dasim.event("sine", Position=250, Amplitude=30))
 "sine Amplitude as text", "type", @() chain(base(), dasim.event("sine", Position=250, Amplitude="big"))
 "Duration zero", "sign", @() dasim.simulate(base(), ev0(), Duration=0, Seed=1)
 "Duration negative", "sign", @() dasim.simulate(base(), ev0(), Duration=-1, Seed=1)
 "Duration as text", "type", @() dasim.simulate(base(), ev0(), Duration="2 s", Seed=1)
 "Duration 1e6 s (memory)", "impossible", @() dasim.simulate(base(), ev0(), Duration=1e6, Seed=1)
 "Seed negative", "sign", @() dasim.simulate(base(), ev0(), Duration=0.2, Seed=-5)
 "Seed 1.5", "type", @() dasim.simulate(base(), ev0(), Duration=0.2, Seed=1.5)
 "Seed NaN", "type", @() dasim.simulate(base(), ev0(), Duration=0.2, Seed=NaN)
 "events given as text", "type", @() dasim.simulate(base(), "walking", Duration=0.2, Seed=1)
 "device is a number", "type", @() dasim.simulate(5, ev0(), Duration=0.2, Seed=1)
 "StartDistance negative", "sign", @() dasim.simulate(base(), ev0(), Duration=0.2, Seed=1, StartDistance=-100)
 "process of a recording that is already processed", "type", @() dasim.process(chain(base(), ev0()))
 "detect Band in the wrong order", "contradiction", @() dasim.detect(chain(base(), ev0()), Band=[200 8])
 "detect Band above the Nyquist frequency", "impossible", @() dasim.detect(chain(base(), ev0()), Band=[8 2000])
 "detect Band as text", "type", @() dasim.detect(chain(base(), ev0()), Band="wide")
 "detect Smooth zero", "sign", @() dasim.detect(chain(base(), ev0()), Smooth=0)
 "detect Threshold as text", "type", @() dasim.detect(chain(base(), ev0()), Threshold="high")
 "detect on a raw recording", "type", @() dasim.detect(dasim.simulate(base(), ev0(), Duration=0.2, Seed=1))
 "calibrateThreshold FalseAlarmRate 0", "sign", @() dasim.calibrateThreshold(base(), FalseAlarmRate=0, NumRuns=20, Duration=0.2)
 "calibrateThreshold FalseAlarmRate 1.5", "impossible", @() dasim.calibrateThreshold(base(), FalseAlarmRate=1.5, NumRuns=20, Duration=0.2)
 "calibrateThreshold 3 runs for rate 0.01", "impossible", @() dasim.calibrateThreshold(base(), FalseAlarmRate=0.01, NumRuns=3, Duration=0.2)
 "evaluate with no recordings", "type", @() dasim.evaluate(@(o) dasim.detect(o), {}, {})
 "importRecording SamplingRate zero", "sign", @() dasim.importRecording(randn(10, 100), SamplingRate=0, ChannelSpacing=1)
 "importRecording ChannelSpacing negative", "sign", @() dasim.importRecording(randn(10, 100), SamplingRate=100, ChannelSpacing=-1)
 "importRecording text instead of data", "type", @() dasim.importRecording("no_such_file.h5", SamplingRate=100, ChannelSpacing=1)
 "makeDataset unknown class", "type", @() dasim.makeDataset(base(), fullfile(tempname, "x.h5"), Classes="dancing")
 "readDataset of a file that does not exist", "type", @() dasim.readDataset("no_such_file.h5")
 "plotWaterfall of a number", "type", @() dasim.plotWaterfall(5)
 "comparePath with empty input", "type", @() dasim.comparePath([], [])
};
n = size(C, 1);
rows = cell(n, 5);
gs = warning('off', 'dasim:device:wavelengthNotUpdated');  restoreW = onCleanup(@() warning(gs));
for i = 1:n
    [r, w] = adCallCatch(C{i, 3});
    if ~r.ok
        if startsWith(r.id, "dasim:"), cls = "STOP (dasim)"; else, cls = "STOP (MATLAB)"; end
        msg = r.msg;  id = r.id;
    elseif w.id ~= ""
        cls = "WARN";  msg = w.msg;  id = w.id;
    else
        cls = "SILENT";  msg = "";  id = "";
    end
    msg = replace(replace(msg, newline, " "), string(fileparts(which('dasim.version'))), "<toolbox>\+dasim");      % no local path in the file
    msg = regexprep(msg, '[A-Za-z]:[^ ]*profiles', '<toolbox>\\profiles');
    rows(i, :) = {i, C{i, 1}, C{i, 2}, cls, id + " | " + msg};
end
T = cell2table(rows, 'VariableNames', {'Case', 'Description', 'Kind', 'Outcome', 'IdAndMessage'});
if nargin > 0, writetable(T, resultCsv); end
close all force
end
