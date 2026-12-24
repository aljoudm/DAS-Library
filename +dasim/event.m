function ev = event(type, opts)
%DASIM.EVENT  Specification of one intrusion event (type, position, parameters). No waveform yet.
%
%   ev = dasim.event("walking", Position=800)
%   ev = dasim.event("sine", Position=400, Frequency=100, Amplitude=30e-9)
%   ev = dasim.event("custom", Position=300, Width=5, Waveform=@(t) 50e-9*sin(2*pi*40*t))
%
%   The waveform dL(t) is created by dasim.simulate, because only it knows the time axis. All events
%   of one simulation share ONE random stream (seed+1), consumed in the order of the event list.
%
%   Position: centre of the stretched fibre section, metres along the fibre (window start = 0).
%   Width [m]: length of the stretched section (default per type, below). Coupling: amplitude factor
%   (default 1). Frequency [Hz], Amplitude [m]: sine only. Waveform: custom only, either a vector
%   with one elongation value [m] per pulse, or a function handle dL = f(t) with t in seconds.
%
%   Params: optional struct overriding fixed waveform parameters (StepInterval, RingFrequency, DecayTime, SwayFrequency,
%   VehicleSpeed, EngineFrequency; see dasim.internal.eventParams for which type has which). Off by default: without
%   Params the waveforms are those of the original. dasim.dataset draws them per window.
%
%   Types and status of their model:
%     sine      calibration (default 100 Hz, 30 nm, width 10 m)           DAS-Simulation define_events.m
%     walking   footsteps 1.8/s, 30 Hz damped rings, width 5 m           DAS-Simulation define_events.m (model assumption)
%     digging   strikes every 1.2 s, 120 Hz rings, width 3 m             DAS-Simulation define_events.m (model assumption)
%     vehicle   Gaussian pass + 25 Hz engine, width 30 m                 DAS-Simulation define_events.m (model assumption); NOT validated against real recordings: passage time and spectrum are wrong (validation/)
%     running   faster, stronger, higher-frequency steps, width 5 m      full-das das_waveform.m  [ASSUMED] no source
%     climbing  irregular grips plus a 2 Hz sway, width 3 m              full-das das_waveform.m  [ASSUMED] no source
%     animal    weak fast steps, width 4 m                               full-das das_waveform.m  [ASSUMED] no source
%     background  band-limited (5-60 Hz) noise, 8 nm rms, width 50 m     full-das das_waveform.m  [ASSUMED] no source
%     custom    your own waveform

arguments
    type (1,1) string
    opts.Position = []
    opts.Width = []
    opts.Coupling = 1
    opts.Frequency = []
    opts.Amplitude = []
    opts.Waveform = []
    opts.Params = []
end

types  = ["sine" "walking" "digging" "vehicle" "running" "climbing" "animal" "background" "custom"];
widths = [10     5         3         30        5         3          4        50           5];
type = lower(type);
k = find(types == type, 1);
if isempty(k)
    error('dasim:event:unknownType', 'Unknown event type "%s". Use one of: %s.', type, strjoin(types, ", "));
end

% Position and Width
if isempty(opts.Position)
    error('dasim:event:noPosition', 'Event "%s" needs Position=<metres along the fibre>.', type);
end
isNum = @(x) isnumeric(x) && isscalar(x) && isreal(x) && isfinite(x);
if ~isNum(opts.Position)
    error('dasim:event:badValue', 'Position must be one finite number (metres).');
end
width = widths(k);
if ~isempty(opts.Width), width = opts.Width; end
if ~isNum(width) || width <= 0
    error('dasim:event:badValue', 'Width must be one positive number (metres).');
end
if ~isNum(opts.Coupling) || opts.Coupling < 0
    error('dasim:event:badValue', 'Coupling must be one number >= 0.');
end

% natural variation: Params overrides the fixed waveform parameters (names in dasim.internal.eventParams)
params = [];
if ~isempty(opts.Params)
    P = dasim.internal.eventParams(type);
    if ~isstruct(opts.Params) || ~isscalar(opts.Params) || ~all(ismember(fieldnames(opts.Params), P.Names))
        error('dasim:event:badParams', 'Params must be a struct with fields from: %s (type "%s").', strjoin(P.Names, ', '), type);
    end
    for f = fieldnames(opts.Params).'
        v = opts.Params.(f{1});
        if ~isNum(v) || v <= 0
            error('dasim:event:badParams', 'Params.%s must be one positive number.', f{1});
        end
    end
    params = opts.Params;
end

% type-specific parameters
freq = [];  amp = [];
if type == "sine"
    freq = 100;  amp = 30e-9;
    if ~isempty(opts.Frequency), freq = opts.Frequency; end
    if ~isempty(opts.Amplitude), amp  = opts.Amplitude; end
    if ~isNum(freq) || freq <= 0 || ~isNum(amp)
        error('dasim:event:badValue', 'Frequency must be positive and Amplitude one finite number.');
    end
elseif ~isempty(opts.Frequency) || ~isempty(opts.Amplitude)
    error('dasim:event:badValue', 'Frequency and Amplitude apply to type "sine" only.');
end
if type == "custom"
    if isempty(opts.Waveform)
        error('dasim:event:noWaveform', 'Event "custom" needs Waveform=<vector or function of t>.');
    end
    if ~(isa(opts.Waveform, 'function_handle') || (isnumeric(opts.Waveform) && isreal(opts.Waveform) && isvector(opts.Waveform)))
        error('dasim:event:badValue', 'Waveform must be a real vector or a function handle.');
    end
elseif ~isempty(opts.Waveform)
    error('dasim:event:badValue', 'Waveform applies to type "custom" only.');
end

ev = struct('Type', type, 'Position', opts.Position, 'Width', width, 'Coupling', opts.Coupling, ...
            'Frequency', freq, 'Amplitude', amp, 'Waveform', {opts.Waveform}, 'Params', {params});
end
