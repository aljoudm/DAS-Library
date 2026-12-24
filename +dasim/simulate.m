function rec = simulate(dev, events, opts)
%DASIM.SIMULATE  Phase-sensitive OTDR recording of a fibre with zero or more events.
%
%   rec = dasim.simulate(dev, ev, Duration=2, Seed=1)
%   rec = dasim.simulate(dev, [ev1 ev2], Seed=7, StartDistance=5000)
%   rec = dasim.simulate(dev, [], Seed=3)                  % fibre at rest
%
%   Adapted from DAS-Simulation simulate_waterfall.m, simulate_trace.m, apply_event.m, pulse.m and
%   detector.m, in one call. Three local random streams (the global stream is never touched):
%       Seed      fibre (positions, then real, then imaginary reflection parts)
%       Seed+1    events, ONE stream drawn in the order of the event list
%       Seed+2    receiver noise (real parts, then imaginary parts)
%
%   dev            from dasim.device         ev   one or several dasim.event structs (or [])
%   Duration [s]   recording length, default dev.DefaultDuration
%   Seed           non-negative integer, default 1
%   StartDistance  [m] the window starts this far along a longer fibre: launched power is lowered by
%                  exp(-2*alpha*StartDistance); positions stay relative to the window start (0)
%   Noise          false = no receiver noise (for tests); default true
%   Verbose        true prints progress
%
%   rec.field  complex single [NumChannels x pulses], measured field (sqrt(W)), rows = distance
%   rec.z [m]  channel positions         rec.t [s]  slow time
%   rec.truth  one entry per event: Type, Position, Width, Coupling, dL (elongation [m] vs t),
%              PositionAlongFiber (= Position + StartDistance)
%   rec.dev, rec.Seed, rec.Duration, rec.StartDistance, rec.Noise

arguments
    dev (1,1) struct
    events = []
    opts.Duration = []
    opts.Seed = 1
    opts.StartDistance = 0
    opts.Noise (1,1) logical = true
    opts.Verbose (1,1) logical = false
end

%% ---- checks ----
if ~all(isfield(dev, {'NumChannels', 'Oversampling', 'NoisePower', 'StrainPhaseFactor', 'DefaultDuration'}))
    error('dasim:simulate:badDevice', 'First input must be a device from dasim.device.');
end
if isempty(opts.Duration), opts.Duration = dev.DefaultDuration; end
if ~(isnumeric(opts.Duration) && isscalar(opts.Duration) && isfinite(opts.Duration) && opts.Duration > 0)
    error('dasim:simulate:badDuration', 'Duration must be one positive number of seconds.');
end
dasim.internal.checkSeed(opts.Seed);
if isempty(events), events = struct('Type', {}, 'Position', {}, 'Width', {}, 'Coupling', {}, ...
        'Frequency', {}, 'Amplitude', {}, 'Waveform', {}); end
need = {'Type', 'Position', 'Width', 'Coupling', 'Frequency', 'Amplitude', 'Waveform'};
if ~isstruct(events) || ~all(isfield(events, need))
    error('dasim:simulate:badEvents', 'Events must come from dasim.event (a struct or a struct array).');
end
for i = 1:numel(events)
    dasim.internal.checkEventInside(dev, events(i).Position, events(i).Width, events(i).Type);
end
Np = dasim.internal.numPulses(dev, opts.Duration);
dasim.internal.checkMemory(dev, opts.Duration);
if opts.Verbose
    fprintf('simulate: %d channels x %d pulses, %d event(s), seed %d\n', dev.NumChannels, Np, numel(events), opts.Seed);
end

%% ---- fibre, events, pulse ----
F = dasim.fiber(dev, Seed=opts.Seed, StartDistance=opts.StartDistance);
t = (0:Np-1) / dev.PulseRate;
Nfine = dev.NumChannels * dev.Oversampling;
sEv = RandStream('mt19937ar', 'Seed', opts.Seed + 1);

truth = struct('Type', {}, 'Position', {}, 'Width', {}, 'Coupling', {}, 'dL', {}, 'PositionAlongFiber', {});
ramp  = zeros(Nfine, numel(events));
phi_t = zeros(numel(events), Np);
for i = 1:numel(events)
    e = events(i);
    dL = dasim.internal.waveform(e, t, sEv, dev);
    truth(i).Type = e.Type;  truth(i).Position = e.Position;  truth(i).Width = e.Width;
    truth(i).Coupling = e.Coupling;  truth(i).dL = dL;  truth(i).PositionAlongFiber = e.Position + opts.StartDistance;
    phi_t(i, :) = dev.StrainPhaseFactor * dL;
    ramp(:, i)  = min(max((F.z_fine(:) - (e.Position - e.Width/2)) / e.Width, 0), 1);
end
p = dasim.internal.pulseShape(dev);

%% ---- waterfall: one trace per pulse ----
E = complex(zeros(dev.NumChannels, Np, 'single'));
os = dev.Oversampling;
tStart = tic;
step = max(1, round(Np / 10));
for m = 1:Np
    h = F.h0;
    if ~isempty(events)
        phi = zeros(size(F.h0));
        for i = 1:numel(events)
            phi = phi + ramp(:, i) * phi_t(i, m);
        end
        h = F.h0 .* exp(1j * phi);
    end
    y = filter(p, 1, h .* F.att);
    y = y(1:os:end);
    E(:, m) = single(y(1:dev.NumChannels));
    if opts.Verbose && mod(m, step) == 0
        fprintf('  %3.0f%%  (%.1f s)\n', 100*m/Np, toc(tStart));
    end
end

%% ---- receiver noise (coherent detection) ----
if opts.Noise
    sNoise = RandStream('mt19937ar', 'Seed', opts.Seed + 2);
    nz = size(E, 1);
    re = randn(sNoise, nz, Np, 'single');
    im = randn(sNoise, nz, Np, 'single');
    n  = complex(re, im);
    re = [];  im = [];
    E  = E + sqrt(dev.NoisePower/2) * n;
end

rec.field = E;
rec.z     = dev.Z;
rec.t     = t;
rec.truth = truth;
rec.dev   = dev;
rec.Seed  = opts.Seed;
rec.Duration = Np / dev.PulseRate;
rec.StartDistance = opts.StartDistance;
rec.Noise = opts.Noise;
if opts.Verbose
    fprintf('simulate: done in %.1f s\n', toc(tStart));
end
end
