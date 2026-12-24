function P = eventParams(type)
%EVENTPARAMS  Waveform parameters of an event type: defaults and the ranges used for natural variation.
%   P = dasim.internal.eventParams("walking")   ->  P.Names, P.Default (struct), P.Range (struct of [lo hi])
%
%   Defaults are the fixed values of DAS-Simulation define_events.m (walking, digging, vehicle) and of
%   full-das das_waveform.m (running, climbing, animal), so the match with the original stays exact.
%   RANGES are [ASSUMED]: no source. They are chosen to OVERLAP between similar classes (walking/running/
%   animal in step rate and ring frequency; climbing/walking/vehicle at 10-45 Hz; digging/running in ring
%   frequency), so that no single frequency identifies a class.
%     StepInterval    [s]  time between steps / strikes (step rate = 1/StepInterval)
%     RingFrequency   [Hz] frequency of the damped ring after each impact
%     DecayTime       [s]  decay time of that ring
%     SwayFrequency   [Hz] climbing: slow body sway
%     VehicleSpeed    [m/s] vehicle: pass envelope width = 10 m / speed (20 m/s gives the original 0.5 s)
%     EngineFrequency [Hz] vehicle: engine tone
type = lower(string(type));
switch type
    case "walking"
        d = {'StepInterval', 1/1.8, [1/2.2 1/1.4]; 'RingFrequency', 30, [20 45]; 'DecayTime', 0.04, [0.03 0.07]};
    case "running"
        d = {'StepInterval', 1/2.8, [1/3.6 1/2.2]; 'RingFrequency', 40, [28 60]; 'DecayTime', 0.03, [0.02 0.05]};
    case "digging"
        d = {'StepInterval', 1.2, [0.8 1.8]; 'RingFrequency', 120, [45 140]; 'DecayTime', 0.08, [0.05 0.12]};
    case "climbing"
        d = {'RingFrequency', 15, [10 30]; 'DecayTime', 0.10, [0.06 0.14]; 'SwayFrequency', 2, [1 3]};
    case "vehicle"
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
