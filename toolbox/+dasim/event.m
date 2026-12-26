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
%   Params the waveforms are those of the original. dasim.makeDataset draws them per window.
%
%   MOVING EVENTS. Speed [m/s] (default 0 = the event stays at Position, exactly as before) and Direction (+1 towards larger
%   distance, default; -1 the other way). The source position is
%       x(t) = Position + Direction * Speed * (t - T/2)        T = Duration; Position = where the source is at mid-recording
%   walking, running, animal: every step is its own impact at the position the walker has at that moment, x(t_j), and stays
%   there (the stride is Speed*StepInterval); one waveform is NOT slid along the fibre.
%   vehicle: a section of Width [m] (default 4 m when Speed > 0, [ASSUMED]) carrying broadband noise whose power falls with
%   frequency plus a weak engine tone, moving along the fibre. A channel sees it for about (Width + GaugeLength)/Speed.
%   vehicle with Speed = 0 is the OLD vehicle (Gaussian pass + tone, 30 m wide, not validated); "vehicle_static" is always the old one.
%   sine and custom can move too. digging and climbing are stationary (Speed must be 0). The event may leave the fibre
%   during the recording (no error; it then has no effect); it must be on the fibre at some time, else dasim:event:outsideFiber.
%   dasim.simulate returns the path in rec.truth(i).Path (position against time).
%
%   Types and status of their model:
%     sine      calibration (default 100 Hz, 30 nm, width 10 m)           DAS-Simulation define_events.m
%     walking   footsteps 1.8/s, 30 Hz damped rings, width 5 m           DAS-Simulation define_events.m (model assumption)
%     digging   strikes every 1.2 s, 120 Hz rings, width 3 m             DAS-Simulation define_events.m (model assumption)
%     vehicle   Gaussian pass + 25 Hz engine, width 30 m                 DAS-Simulation define_events.m (model assumption); with Speed = 0 NOT validated: passage time and spectrum are wrong (validation/). Speed > 0: new moving model, tuned on the Brno dev recordings
%     vehicle_static  the old vehicle, never moves                           same as vehicle with Speed = 0
%     running   faster, stronger, higher-frequency steps, width 5 m      full-das das_waveform.m  [ASSUMED] no source
%     climbing  irregular grips plus a 2 Hz sway, width 3 m              full-das das_waveform.m  [ASSUMED] no source
%     animal    weak fast steps, width 4 m                               full-das das_waveform.m  [ASSUMED] no source
%     background  band-limited (5-60 Hz) noise, 8 nm rms, width 50 m     full-das das_waveform.m  [ASSUMED] no source
%     custom    your own waveform
%
%   Example
%     ev = dasim.event("walking", Position=400, Speed=1.5);  rec = dasim.simulate(dasim.device("generic", FiberLength=800), ev, Duration=2, Seed=1);
%
%   See also dasim.simulate, dasim.device, dasim.makeDataset.

arguments
    type (1,1) string
    opts.Position = []
    opts.Width = []
    opts.Coupling = 1
    opts.Frequency = []
    opts.Amplitude = []
    opts.Waveform = []
    opts.Params = []
    opts.Speed = 0
    opts.Direction = 1
end

types  = ["sine" "walking" "digging" "vehicle" "running" "climbing" "animal" "background" "custom" "vehicle_static"];
widths = [10     5         3         30        5         3          4        50           5        30];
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
    error('dasim:event:badValue', 'Position must be one finite number in metres along the fibre. Example: Position=400.');
end
if ~isNum(opts.Speed) || opts.Speed < 0
    error('dasim:event:badValue', 'Speed must be one finite number >= 0 in m/s (0 = the event stays). Example: Speed=1.5 for a walker.');
end
if ~(isNum(opts.Direction) && (opts.Direction == 1 || opts.Direction == -1))
    error('dasim:event:badValue', 'Direction must be +1 (towards larger distance) or -1 (the other way); use Direction=1 or Direction=-1.');
end
if opts.Speed > 0 && ~ismember(type, ["sine" "walking" "running" "animal" "vehicle" "custom"])
    error('dasim:event:notMovable', 'Event "%s" cannot move (Speed must be 0). Moving types: sine, walking, running, animal, vehicle, custom.', type);
end
width = widths(k);
if type == "vehicle" && opts.Speed > 0, width = 4; end            % [ASSUMED] width of a moving vehicle's source
if ~isempty(opts.Width), width = opts.Width; end
if ~isNum(width) || width <= 0
    error('dasim:event:badValue', 'Width must be one positive number in metres (length of the stretched section). Example: Width=4.');
end
if ~isNum(opts.Coupling) || opts.Coupling < 0
    error('dasim:event:badValue', 'Coupling must be one number >= 0 (amplitude factor, 1 = the default). Use for example Coupling=0.5.');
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
            error('dasim:event:badParams', 'Params.%s must be one positive number (see help dasim.event for the unit). Remove it to use the default.', f{1});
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
        error('dasim:event:badValue', 'Frequency must be one positive number in Hz and Amplitude one finite number in metres (for example Frequency=100, Amplitude=30e-9).');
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
    error('dasim:event:badValue', 'Waveform applies to type "custom" only. Use dasim.event("custom", Waveform=...), or remove Waveform.');
end

ev = struct('Type', type, 'Position', opts.Position, 'Width', width, 'Coupling', opts.Coupling, ...
            'Frequency', freq, 'Amplitude', amp, 'Waveform', {opts.Waveform}, 'Params', {params}, 'Speed', opts.Speed, 'Direction', opts.Direction);
end
