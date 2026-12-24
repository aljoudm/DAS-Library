function dL = waveform(ev, t, s, dev)
%WAVEFORM  Elongation dL(t) [m] of one event specification (1 x numel(t)).
%   dL = dasim.internal.waveform(ev, t, s, dev)
%     ev   one event from dasim.event      t   slow-time axis [s]
%     s    the ONE random stream of the events (seed+1), consumed in the order of the event list
%     dev  device (only PulseRate is used, by the background event)
%
%   sine, walking, digging, vehicle: formulas and draw order of DAS-Simulation define_events.m.
%   running, climbing, animal, background: full-das das_waveform.m ([ASSUMED], no source), with two
%   differences: impact trains stop at the end of the recording (define_events convention), and the
%   background uses an FFT band-pass normalised to 8 nm rms (see the background case).
T = numel(t) / dev.PulseRate;               % recording length [s]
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
        dL = impacts(t, train(0.2, q.StepInterval, 0.03, T, s), 60e-9, q.RingFrequency, q.DecayTime, s);
    case 'running'
        dL = impacts(t, train(0.2, q.StepInterval, 0.03, T, s), 90e-9, q.RingFrequency, q.DecayTime, s);
    case 'digging'
        dL = impacts(t, train(0.3, q.StepInterval, 0.05, T, s), 80e-9, q.RingFrequency, q.DecayTime, s);
    case 'climbing'
        tk = sort(T * rand(s, 1, 4));
        dL = impacts(t, tk, 40e-9, q.RingFrequency, q.DecayTime, s) + 30e-9 * sin(2*pi*q.SwayFrequency*t + 2*pi*rand(s));
    case 'vehicle'
        env = exp(-((t - T/2) / (10 / q.VehicleSpeed)).^2);
        dL = 100e-9 * env .* (0.6 + 0.4*sin(2*pi*q.EngineFrequency*t));
    case 'animal'
        dL = impacts(t, train(0.1, q.StepInterval, 0.04, T, s), 20e-9, q.RingFrequency, q.DecayTime, s);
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
end

function tk = train(t0, step, jit, T, s)
% impact times: regular train from t0 with step up to T, timing jitter jit [s] (define_events.m)
tk = t0 : step : T;
tk = tk + jit * randn(s, size(tk));
end

function dL = impacts(t, tk, A, f_ring, t_decay, s)
% Sum of damped oscillations starting at times tk (one per impact), amplitude +-10 % (define_events.m)
dL = zeros(size(t));
for j = 1:numel(tk)
    tt = t - tk(j);
    on = tt >= 0;
    Aj = A * (1 + 0.1*randn(s));
    dL(on) = dL(on) + Aj * exp(-tt(on)/t_decay) .* sin(2*pi*f_ring*tt(on));
end
end
