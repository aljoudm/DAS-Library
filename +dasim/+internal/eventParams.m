function P = eventParams(type)
%EVENTPARAMS  Waveform parameters of an event type: defaults and the ranges used for natural variation.
%   P = dasim.internal.eventParams("walking")   ->  P.Names, P.Default (struct), P.Range (struct of [lo hi])
%
%   Defaults are the fixed values of DAS-Simulation define_events.m (walking, digging, vehicle) and of
%   full-das das_waveform.m (running, climbing, animal), so the match with the original stays exact.
%   RANGES are [ASSUMED]: no source, except walking RingFrequency:
%     walking RingFrequency [8 39] Hz  [FITTED: Brno, 6 events; checked on 5]  fitted on the 6 walking events of one Brno recording, checked on the
%     5 events of another (validation/). The lower limit 8 Hz is the lower edge of our analysis band: below it nothing is measured.
%     The default (30 Hz) is unchanged. The ranges of the static vehicle are NOT validated (passage time and spectrum are wrong, see validation/).
%   The other ranges are [ASSUMED]: no source. They are chosen to OVERLAP between similar classes (walking/running/
%   animal in step rate and ring frequency; climbing/walking/vehicle at 10-45 Hz; digging/running in ring
%   frequency), so that no single frequency identifies a class.
%     StepInterval    [s]  time between steps / strikes (step rate = 1/StepInterval)
%     RingFrequency   [Hz] frequency of the damped ring after each impact
%     DecayTime       [s]  decay time of that ring
%     SwayFrequency   [Hz] climbing: slow body sway
%     VehicleSpeed    [m/s] vehicle: pass envelope width = 10 m / speed (20 m/s gives the original 0.5 s)
%     EngineFrequency [Hz] vehicle: engine tone
%     SpectralSlope   [-]  moving vehicle (Speed > 0) only: the broadband power above EngineFrequency falls as f^-SpectralSlope; EngineFrequency is
%                          then also the frequency of the maximum of the broadband part. [ASSUMED] ranges until tuned, see validation/
%   Moving vehicle (type "vehicle"): EngineFrequency [16 48] Hz and SpectralSlope [4 8] [FITTED: Brno, 16 dev events; the 2 held-out events
%   were already seen, so this is NOT an independent test]. EngineFrequency follows the peak frequencies of the dev recordings (18-46 Hz),
%   SpectralSlope the log-log slope of their spectra (-4.3 to -0.6). The static vehicle keeps its [ASSUMED] ranges. Defaults unchanged (25 Hz).
%   "vehicle_static" is the old vehicle (VehicleSpeed, EngineFrequency only).
type = lower(string(type));
switch type
    case "walking"
        d = {'StepInterval', 1/1.8, [1/2.2 1/1.4]; 'RingFrequency', 30, [8 39]; 'DecayTime', 0.04, [0.03 0.07]};
    case "running"
        d = {'StepInterval', 1/2.8, [1/3.6 1/2.2]; 'RingFrequency', 40, [28 60]; 'DecayTime', 0.03, [0.02 0.05]};
    case "digging"
        d = {'StepInterval', 1.2, [0.8 1.8]; 'RingFrequency', 120, [45 140]; 'DecayTime', 0.08, [0.05 0.12]};
    case "climbing"
        d = {'RingFrequency', 15, [10 30]; 'DecayTime', 0.10, [0.06 0.14]; 'SwayFrequency', 2, [1 3]};
    case "vehicle"
        d = {'VehicleSpeed', 20, [8 30]; 'EngineFrequency', 25, [16 48]; 'SpectralSlope', 6, [4 8]};
    case "vehicle_static"
        d = {'VehicleSpeed', 20, [8 30]; 'EngineFrequency', 25, [12 45]};
    case "animal"
        d = {'StepInterval', 1/4, [1/6 1/2.5]; 'RingFrequency', 45, [30 70]; 'DecayTime', 0.03, [0.02 0.05]};
    otherwise
        d = cell(0, 3);
end
P.Names = string(d(:, 1)).';
P.Default = struct();  P.Range = struct();
for i = 1:size(d, 1)
    P.Default.(d{i, 1}) = d{i, 2};
    P.Range.(d{i, 1})   = d{i, 3};
end
end
