function [dL, comp] = waveform(ev, t, s, dev)
%WAVEFORM  Elongation dL(t) [m] of one event specification (1 x numel(t)).
%   dL = dasim.internal.waveform(ev, t, s, dev)
%     ev   one event from dasim.event      t   slow-time axis [s]
%     s    the ONE random stream of the events (seed+1), consumed in the order of the event list
%     dev  device (only PulseRate is used, by the background event)
%   comp (second output): for impact types (walking, running, digging, climbing, animal) comp.tk = impact times [s] and comp.Dk =
%   the elongation of every single impact (one row each, coupling included); sum(Dk) is dL. Empty for the other types.
%   A moving vehicle (ev.Speed > 0) is broadband noise whose power falls with frequency plus a weak engine tone; the old model
%   (Gaussian pass + tone) is used for Speed = 0 and always for "vehicle_static".
%
%   sine, walking, digging, vehicle: formulas and draw order of DAS-Simulation define_events.m.
%   running, climbing, animal, background: full-das das_waveform.m ([ASSUMED], no source), with two
%   differences: impact trains stop at the end of the recording (define_events convention), and the
%   background uses an FFT band-pass normalised to 8 nm rms (see the background case).
T = numel(t) / dev.PulseRate;               % recording length [s]
comp = [];
moving = isfield(ev, 'Speed') && ev.Speed > 0;
q = dasim.internal.eventParams(ev.Type).Default;   % fixed original values, overridden by ev.Params
if isstruct(ev.Params)
    for f = fieldnames(ev.Params).'
        q.(f{1}) = ev.Params.(f{1});
    end
end
switch char(ev.Type)
    case 'sine'
        dL = ev.Amplitude * sin(2*pi*ev.Frequency*t);
    case 'walking'
        [dL, comp] = impacts(t, train(0.2, q.StepInterval, 0.03, T, s), 60e-9, q.RingFrequency, q.DecayTime, s);
    case 'running'
        [dL, comp] = impacts(t, train(0.2, q.StepInterval, 0.03, T, s), 90e-9, q.RingFrequency, q.DecayTime, s);
    case 'digging'
        [dL, comp] = impacts(t, train(0.3, q.StepInterval, 0.05, T, s), 80e-9, q.RingFrequency, q.DecayTime, s);
    case 'climbing'
        tk = sort(T * rand(s, 1, 4));
        [d0, comp] = impacts(t, tk, 40e-9, q.RingFrequency, q.DecayTime, s);
        dL = d0 + 30e-9 * sin(2*pi*q.SwayFrequency*t + 2*pi*rand(s));
    case 'vehicle'
        if moving
            dL = movingVehicle(t, q, s, dev);
        else
            env = exp(-((t - T/2) / (10 / q.VehicleSpeed)).^2);
            dL = 100e-9 * env .* (0.6 + 0.4*sin(2*pi*q.EngineFrequency*t));
        end
    case 'vehicle_static'
        env = exp(-((t - T/2) / (10 / q.VehicleSpeed)).^2);
        dL = 100e-9 * env .* (0.6 + 0.4*sin(2*pi*q.EngineFrequency*t));
    case 'animal'
        [dL, comp] = impacts(t, train(0.1, q.StepInterval, 0.04, T, s), 20e-9, q.RingFrequency, q.DecayTime, s);
    case 'background'
        % White noise, ideal 5-60 Hz band, scaled to 8 nm rms. For white noise of unit variance the
        % band keeps the fraction (60-5)/(fs/2) of the variance, so the scale is exact in expectation
        % (the original divided by a fixed 0.25, which equals this only near one pulse rate).
        x  = randn(s, 1, numel(t));
        xf = dasim.internal.bandpass(x, dev.PulseRate, [5 60], 2);
        dL = 8e-9 * xf / sqrt((60 - 5) / (dev.PulseRate/2));
    case 'custom'
        if isa(ev.Waveform, 'function_handle')
            dL = ev.Waveform(t);
        else
            dL = ev.Waveform;
        end
        if ~(isnumeric(dL) && isreal(dL) && all(isfinite(dL(:))) && numel(dL) == numel(t))
            error('dasim:event:waveformLength', ...
                'Custom waveform must be %d finite real values (one per pulse: Duration*PulseRate) or a function of t returning them; got %d.', ...
                numel(t), numel(dL));
        end
        dL = reshape(dL, 1, []);
    otherwise
        error('dasim:event:unknownType', 'Unknown event type "%s".', char(ev.Type));
end
dL = ev.Coupling * dL;
if ~isempty(comp), comp.Dk = ev.Coupling * comp.Dk; end
end

function tk = train(t0, step, jit, T, s)
% impact times: regular train from t0 with step up to T, timing jitter jit [s] (define_events.m)
tk = t0 : step : T;
tk = tk + jit * randn(s, size(tk));
end

function [dL, comp] = impacts(t, tk, A, f_ring, t_decay, s)
% Sum of damped oscillations starting at times tk (one per impact), amplitude +-10 % (define_events.m).
% comp.Dk(j,:) is impact j alone; dL is accumulated in the original order (bit-identical to the original).
dL = zeros(size(t));
Dk = zeros(numel(tk), numel(t));
for j = 1:numel(tk)
    tt = t - tk(j);
    on = tt >= 0;
    Aj = A * (1 + 0.1*randn(s));
    c = Aj * exp(-tt(on)/t_decay) .* sin(2*pi*f_ring*tt(on));
    dL(on) = dL(on) + c;
    Dk(j, on) = c;
end
comp = struct('tk', tk(:).', 'Dk', Dk);
end

function dL = movingVehicle(t, q, s, dev)
% Moving vehicle: broadband noise with a maximum at EngineFrequency, rising as f^2 below it and falling as f^-SpectralSlope above it
%   P(f) = (f/fc)^2 / (1 + (f/fc)^(SpectralSlope+2)),  fc = EngineFrequency,
% rms 40 nm, plus a weak engine tone at fc (rms = 0.5 x the broadband rms). All [ASSUMED] shape; the rise (exponent 2), the tone
% fraction and 40 nm are [SIM SETTING] (40 nm keeps peaks of about 4 sigma below the unwrapping limit pi/k_strain). The range of fc
% and of the slope come from the dev recordings of the Brno study (validation/). Draws: randn(1,n), then rand.
n = numel(t);  fs = dev.PulseRate;
x = randn(s, 1, n);
f = (0:n-1) * fs / n;  fa = min(f, fs - f);
u = fa / q.EngineFrequency;
H = sqrt(u.^2 ./ (1 + u.^(q.SpectralSlope + 2)));
y = real(ifft(fft(x) .* H));
y = y / std(y);
dL = 40e-9 * y + 40e-9 * 0.5 * sqrt(2) * sin(2*pi*q.EngineFrequency*t + 2*pi*rand(s));
end
