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
%       (Seed+3 is used by dasim.makeDataset for the window values, Seed+4 by NoisyChannels and NoiseModel, Seed+5 by NoiseModel.) Neighbouring seeds therefore share streams:
%       use seeds at least 10 apart for independent runs (dasim.makeDataset does).
%
%   dev            from dasim.device         ev   one or several dasim.event structs (or [])
%   Duration [s]   recording length, default dev.DefaultDuration
%   Seed           non-negative integer, default 1
%   StartDistance  [m] the window starts this far along a longer fibre: launched power is lowered by
%                  exp(-2*alpha*StartDistance); positions stay relative to the window start (0)
%   Noise          false = no receiver noise (for tests); default true
%   NoisyChannels  struct(Fraction=0.05, Boost=10) or [] (default, off). Fixed noisy channels, as in real recordings (fading points, bad
%                  connectors): a fraction of the channels, chosen once from the Seed (a separate random stream Seed+4), get a receiver noise
%                  amplitude Boost times larger for the whole recording. Values [ASSUMED], not fitted to any recording. Off = identical to before.
%   NoiseModel     struct from dasim.noiseFromRecording (default [] = off; not together with NoisyChannels). One recording of the model is drawn (stream Seed+5);
%                  its fraction of the channels (fixed for the recording, stream Seed+4) gets its noise amplitude ratio times larger, and the receiver noise is coloured in time by the measured spectrum shape. Needs dev.PulseRate and
%                  dev.ChannelSpacing equal to those of the model. MatchLevel=true (default false) also scales the noise so that its rms in the model's band
%                  equals nm.Level (needs Units="m" and a known gauge equal to dev.GaugeLength, else a clear error).
%   AdaptNoise     false (default): the device must have the model's pulse rate and channel spacing (else error). true: allowed only where the model was measured
%                  and where the adaptation passed its check on real data. STATUS (validation/NOISE_MODEL_RESULTS.md): a lower rate and a coarser spacing FAILED the check and are
%                  LOCKED (error dasim:simulate:noiseAdaptLocked; UnlockAdapt=true, for validation/noiseModelLoo.m only, runs them anyway); a different gauge works with a warning but
%                  could not be checked on real data (the gauge of the Brno data is unknown). Code of the locked cases: a LOWER pulse rate (spectrum of the model up to the new Nyquist frequency; AntiAlias=false (default) folds the energy between the new Nyquist
%                  frequency and the model's limit back, as a sampler without filter would [ASSUMED]; AntiAlias=true does not fold), a COARSER spacing (warning, the fraction of
%                  noisy channels is kept [ASSUMED]), a different gauge (warning, shape only). A higher rate or a finer spacing is an error: it was never measured.
%                  rec.NoiseAdapted lists what was adapted (empty when nothing).
%   SiteSeed       default [] (= Seed, nothing changes). One recording site: with SiteSeed the FIBRE (fading points) and the positions of the noisy channels / the
%                  noise-model recording (streams SiteSeed, SiteSeed+4, SiteSeed+5) come from SiteSeed, while the receiver noise, the events and the window values still come
%                  from Seed. Runs with the same SiteSeed and different Seeds are different recordings of the same fibre (a baseline recorded before use, dasim.channelBaseline).
%                  Use SiteSeeds at least 10 apart from each other and from all Seeds.
%   Verbose        true prints progress
%
%   rec.field  complex single [NumChannels x pulses], measured field (sqrt(W)), rows = distance
%   rec.z [m]  channel positions         rec.t [s]  slow time
%   rec.truth  one entry per event: Type, Position, Width, Coupling, dL (elongation [m] vs t),
%              PositionAlongFiber (= Position + StartDistance), Speed, Direction,
%              Path [m] (1 x pulses: position of the source against time, window coordinates; constant for an event that stays),
%              OnFiber (1 x pulses, true while the stretched section overlaps the fibre),
%              StepTimes, StepPositions (impact types: time and position of every impact; empty for the others).
%              Position is where the source is at mid-recording. A moving event (dasim.event Speed > 0) may leave the fibre.
%   rec.NoisyChannels  indices of the noisy channels ([] when the option is off)
%   rec.dev, rec.Seed, rec.Duration, rec.StartDistance, rec.Noise
%
%   Example
%     rec = dasim.simulate(dasim.device("generic", FiberLength=200, PulseRate=1000), dasim.event("walking", Position=100), Duration=2, Seed=1);
%
%   See also dasim.process, dasim.event, dasim.device, dasim.noiseFromRecording.

arguments
    dev
    events = []
    opts.Duration = []
    opts.Seed = 1
    opts.SiteSeed = []
    opts.StartDistance = 0
    opts.Noise (1,1) logical = true
    opts.NoisyChannels = []
    opts.NoiseModel = []
    opts.MatchLevel (1,1) logical = false
    opts.AdaptNoise (1,1) logical = false
    opts.AntiAlias (1,1) logical = false
    opts.UnlockAdapt (1,1) logical = false
    opts.Verbose (1,1) logical = false
end

%% ---- checks ----
if ~(isstruct(dev) && isscalar(dev) && all(isfield(dev, {'NumChannels', 'Oversampling', 'NoisePower', 'StrainPhaseFactor', 'DefaultDuration'})))
    error('dasim:simulate:badDevice', 'First input must be a device from dasim.device. Make one with  dev = dasim.device("generic")  and pass dev.');
end
if isempty(opts.Duration), opts.Duration = dev.DefaultDuration; end
if ~(isnumeric(opts.Duration) && isscalar(opts.Duration) && isfinite(opts.Duration) && opts.Duration > 0)
    error('dasim:simulate:badDuration', 'Duration must be one positive number of seconds.');
end
dasim.internal.checkSeed(opts.Seed);
site = opts.Seed;
if ~isempty(opts.SiteSeed), dasim.internal.checkSeed(opts.SiteSeed);  site = opts.SiteSeed; end
if isempty(events), events = struct('Type', {}, 'Position', {}, 'Width', {}, 'Coupling', {}, ...
        'Frequency', {}, 'Amplitude', {}, 'Waveform', {}); end
need = {'Type', 'Position', 'Width', 'Coupling', 'Frequency', 'Amplitude', 'Waveform'};
if ~isstruct(events) || ~all(isfield(events, need))
    error('dasim:simulate:badEvents', 'Events must come from dasim.event (a struct or a struct array).');
end
speed = zeros(1, numel(events));  dirn = ones(1, numel(events));
for i = 1:numel(events)
    if isfield(events, 'Speed'), speed(i) = events(i).Speed; end
    if isfield(events, 'Direction'), dirn(i) = events(i).Direction; end
    if speed(i) == 0      % a moving event only has to be on the fibre at some time (checked below)
        dasim.internal.checkEventInside(dev, events(i).Position, events(i).Width, events(i).Type);
    end
end
Np = dasim.internal.numPulses(dev, opts.Duration);
dasim.internal.checkMemory(dev, opts.Duration);
if opts.Verbose
    fprintf('simulate: %d channels x %d pulses, %d event(s), seed %d\n', dev.NumChannels, Np, numel(events), opts.Seed);
end

noiseAdapted = strings(1, 0);
if ~isempty(opts.NoiseModel)
    nmod = opts.NoiseModel;
    if ~isempty(opts.NoisyChannels), error('dasim:simulate:noiseOptions', 'Give NoiseModel OR NoisyChannels, not both. Remove one of them: NoiseModel is measured from a recording, NoisyChannels is an assumed fraction and boost.'); end
    if ~(isstruct(nmod) && all(isfield(nmod, {'fs', 'ChannelSpacing', 'Fractions', 'RecordingRatios', 'Freq', 'Shape', 'Level'})))
        error('dasim:simulate:badNoiseModel', 'NoiseModel must come from dasim.noiseFromRecording.');
    end
    sameRate = abs(nmod.fs - dev.PulseRate) <= 1e-6 * dev.PulseRate;  sameSpacing = abs(nmod.ChannelSpacing - dev.ChannelSpacing) <= 1e-3 * dev.ChannelSpacing;
    if ~(sameRate && sameSpacing)
        if ~opts.AdaptNoise
            error('dasim:simulate:noiseModelMismatch', 'The noise model was measured at %.6g Hz and %.6g m spacing; the device has %.6g Hz and %.6g m. Make the device match (PulseRate, ChannelSpacing), or use AdaptNoise=true for a slower rate or coarser spacing.', ...
                nmod.fs, nmod.ChannelSpacing, dev.PulseRate, dev.ChannelSpacing);
        end
        if dev.PulseRate > nmod.fs * (1 + 1e-6)
            error('dasim:simulate:noiseModelExtrapolation', 'AdaptNoise cannot extrapolate: the device pulse rate %.6g Hz is above the %.6g Hz of the model (frequencies above %.6g Hz were never measured).', dev.PulseRate, nmod.fs, nmod.fs/2);
        end
        if dev.ChannelSpacing < nmod.ChannelSpacing * (1 - 1e-3)
            error('dasim:simulate:noiseModelExtrapolation', 'AdaptNoise cannot extrapolate: the device channel spacing %.6g m is finer than the %.6g m of the model.', dev.ChannelSpacing, nmod.ChannelSpacing);
        end
        % LOCKED: both adaptations failed their check on the Brno dev recordings (validation/NOISE_MODEL_RESULTS.md, addendum 3 of NOISE_MODEL_RULES.md)
        if ~sameRate && ~opts.UnlockAdapt
            error('dasim:simulate:noiseAdaptLocked', 'AdaptNoise to a lower pulse rate is locked: on real data (Brno, 500 -> 250 Hz) the spectrum shape differed by 2.4 dB (limit 2 dB). Use a device with the model''s pulse rate (%.6g Hz).', nmod.fs);
        end
        if ~sameSpacing && ~opts.UnlockAdapt
            error('dasim:simulate:noiseAdaptLocked', 'AdaptNoise to a coarser channel spacing is locked: on real data (Brno, every 2nd channel) the spread of the channel level was 1.8 to 2.5 times that of the real windows (limit 1.5). Use a device with the model''s spacing (%.6g m).', nmod.ChannelSpacing);
        end
    end
    if ~sameRate
        noiseAdapted(end+1) = sprintf("rate %.6g -> %.6g Hz: spectrum of the model up to the new Nyquist frequency; %s", nmod.fs, dev.PulseRate, ...
            ternary(opts.AntiAlias, "AntiAlias=true: no energy folded back (data assumed low-passed before sampling)", "AntiAlias=false: energy between the new Nyquist frequency and the model's upper limit folded back [ASSUMED: pulses sample the field without a filter]"));
    end
    if ~sameSpacing
        warning('dasim:simulate:noiseChannelSpacing', 'Noise model measured at %.6g m channel spacing, device has %.6g m: the fraction of noisy channels is kept [ASSUMED].', nmod.ChannelSpacing, dev.ChannelSpacing);
        noiseAdapted(end+1) = sprintf("channel spacing %.6g -> %.6g m: fraction of noisy channels kept [ASSUMED]", nmod.ChannelSpacing, dev.ChannelSpacing);
    end
    if opts.AdaptNoise && isnumeric(nmod.GaugeLength) && abs(nmod.GaugeLength - dev.GaugeLength) > 0.01 * dev.GaugeLength
        warning('dasim:simulate:noiseGaugeDiffers', 'Noise model measured with gauge %.4g m, device has %.4g m: only the shape of the model is used; MatchLevel is not possible.', nmod.GaugeLength, dev.GaugeLength);
        noiseAdapted(end+1) = sprintf("gauge %.4g -> %.4g m: shape only", nmod.GaugeLength, dev.GaugeLength);
    end
end
levelScale = 1;
if opts.MatchLevel
    if isempty(opts.NoiseModel), error('dasim:simulate:matchNeedsModel', 'MatchLevel needs a measured noise model. Add NoiseModel=dasim.noiseFromRecording(quietRecordings), or remove MatchLevel=true.'); end
    dasim.internal.requireKnown(opts.NoiseModel, 'units', 'simulate(MatchLevel=true)');
    if isfield(opts.NoiseModel, 'Units') && opts.NoiseModel.Units ~= "m"
        error('dasim:importRecording:unknownUnits', 'simulate(MatchLevel=true) needs a noise model in metres; this one is in "%s".', opts.NoiseModel.Units);
    end
    dasim.internal.requireKnown(opts.NoiseModel, 'gauge', 'simulate(MatchLevel=true)');
    if abs(opts.NoiseModel.GaugeLength - dev.GaugeLength) > 0.01 * dev.GaugeLength
        error('dasim:simulate:gaugeMismatch', 'Noise model gauge %.4g m differs from the device gauge %.4g m: the level is not transferable.', opts.NoiseModel.GaugeLength, dev.GaugeLength);
    end
    pil = dasim.simulate(dev, [], Duration=min(2, opts.Duration), Seed=opts.Seed, SiteSeed=site, StartDistance=opts.StartDistance, NoiseModel=opts.NoiseModel);
    po = dasim.process(pil);
    rb = dasim.internal.noiseStats(po.dL, po.fs, opts.NoiseModel.Band);
    levelScale = opts.NoiseModel.Level / median(rb);
end

%% ---- fibre, events, pulse ----
F = dasim.fiber(dev, Seed=site, StartDistance=opts.StartDistance);
t = (0:Np-1) / dev.PulseRate;
Nfine = dev.NumChannels * dev.Oversampling;
sEv = RandStream('mt19937ar', 'Seed', opts.Seed + 1);

Tdur = Np / dev.PulseRate;
Lsim = dev.NumChannels * dev.Oversampling * dev.FineSpacing;
truth = struct('Type', {}, 'Position', {}, 'Width', {}, 'Coupling', {}, 'dL', {}, 'PositionAlongFiber', {}, 'Speed', {}, ...
               'Direction', {}, 'Path', {}, 'OnFiber', {}, 'StepTimes', {}, 'StepPositions', {});
% components of the stretch: a fixed section (ramp column, elongation row) or a section that moves with the event (path)
rampS = cell(1, 0);  phiS = cell(1, 0);          % fixed sections: one per static event, one per step of a moving walker
pathPos = cell(1, 0);  pathW = zeros(1, 0);  phiP = cell(1, 0);   % moving sections
zf = F.z_fine(:);
sec = @(pos, w) min(max((zf - (pos - w/2)) / w, 0), 1);
for i = 1:numel(events)
    e = events(i);
    [dL, comp] = dasim.internal.waveform(e, t, sEv, dev);
    path = e.Position + dirn(i) * speed(i) * (t - Tdur/2);
    onF = path + e.Width/2 > 0 & path - e.Width/2 < Lsim;
    if speed(i) > 0 && ~any(onF)
        error('dasim:event:outsideFiber', 'Event "%s" (Speed %.4g m/s) is never on the fibre (0 to %.6g m) during the recording.', e.Type, speed(i), Lsim);
    end
    truth(i).Type = e.Type;  truth(i).Position = e.Position;  truth(i).Width = e.Width;
    truth(i).Coupling = e.Coupling;  truth(i).dL = dL;  truth(i).PositionAlongFiber = e.Position + opts.StartDistance;
    truth(i).Speed = speed(i);  truth(i).Direction = dirn(i);  truth(i).Path = path;  truth(i).OnFiber = onF;
    truth(i).StepTimes = [];  truth(i).StepPositions = [];
    if ~isempty(comp)
        truth(i).StepTimes = comp.tk;
        truth(i).StepPositions = e.Position + dirn(i) * speed(i) * (comp.tk - Tdur/2);
    end
    if speed(i) == 0
        phiS{end+1} = dev.StrainPhaseFactor * dL;  %#ok<AGROW>
        rampS{end+1} = sec(e.Position, e.Width);  %#ok<AGROW>
    elseif ~isempty(comp)                                % moving walker: every step is a fixed impact where it fell
        for j = 1:numel(comp.tk)
            pj = truth(i).StepPositions(j);
            if pj + e.Width/2 > 0 && pj - e.Width/2 < Lsim && any(comp.Dk(j, :))
                phiS{end+1} = dev.StrainPhaseFactor * comp.Dk(j, :);  %#ok<AGROW>
                rampS{end+1} = sec(pj, e.Width);  %#ok<AGROW>
            end
        end
    else                                                 % continuous moving source
        pathPos{end+1} = path;  pathW(end+1) = e.Width;  phiP{end+1} = dev.StrainPhaseFactor * dL;  %#ok<AGROW>
    end
end
ramp  = [rampS{:}];
phi_t = vertcat(phiS{:});

% two ways in which the recovered numbers would be wrong without any message: a phase change beyond +-pi (the phase wraps), and a vibration above half the pulse rate (it is aliased)
maxDL = pi / dev.StrainPhaseFactor;  Geff = dev.GaugeSamples * dev.ChannelSpacing;
for i = 1:numel(events)
    gaugeDL = max(abs(truth(i).dL)) * min(1, Geff / truth(i).Width);     % elongation over one gauge length at the strongest moment
    if gaugeDL > maxDL
        warning('dasim:simulate:phaseBeyondLimit', ['Event "%s": the elongation over one gauge length reaches about %.3g nm, above the limit of %.3g nm (a phase change of pi): ' ...
            'dasim.process returns wrapped, wrong values for it. Lower Coupling or Amplitude, or (for a wide event) use a shorter GaugeLength.'], truth(i).Type, gaugeDL * 1e9, maxDL * 1e9);
    end
    fq = eventTones(events(i));
    if any(fq >= dev.PulseRate / 2)
        warning('dasim:simulate:aboveNyquist', ['Event "%s" has a vibration at %.4g Hz, but a pulse rate of %.4g Hz shows frequencies only up to %.4g Hz: it is aliased and appears at a wrong frequency. ' ...
            'Raise PulseRate (the limit for this fibre is %.4g Hz) or lower the frequency.'], truth(i).Type, max(fq), dev.PulseRate, dev.PulseRate / 2, dev.PulseRateMax);
    end
end
p = dasim.internal.pulseShape(dev);

%% ---- waterfall: one trace per pulse ----
E = complex(zeros(dev.NumChannels, Np, 'single'));
os = dev.Oversampling;
tStart = tic;
step = max(1, round(Np / 10));
nS = size(ramp, 2);  nP = numel(pathPos);
for m = 1:Np
    h = F.h0;
    if nS + nP > 0
        phi = zeros(size(F.h0));
        for i = 1:nS
            if phi_t(i, m) ~= 0, phi = phi + ramp(:, i) * phi_t(i, m); end
        end
        for i = 1:nP
            phi = phi + sec(pathPos{i}(m), pathW(i)) * phiP{i}(m);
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
noisyIdx = [];  noiseModelUsed = [];
if opts.Noise
    sNoise = RandStream('mt19937ar', 'Seed', opts.Seed + 2);
    nz = size(E, 1);
    re = randn(sNoise, nz, Np, 'single');
    im = randn(sNoise, nz, Np, 'single');
    n  = complex(re, im);
    re = [];  im = [];
    gain = ones(nz, 1, 'single');
    if ~isempty(opts.NoisyChannels)
        nc = opts.NoisyChannels;
        if ~(isstruct(nc) && isscalar(nc) && all(isfield(nc, {'Fraction', 'Boost'})) && nc.Fraction > 0 && nc.Fraction < 1 && nc.Boost >= 1)
            error('dasim:simulate:badNoisyChannels', 'NoisyChannels must be [] or struct(Fraction=0.05, Boost=10) with 0 < Fraction < 1 and Boost >= 1.');
        end
        sN = RandStream('mt19937ar', 'Seed', site + 4);
        noisyIdx = sort(randperm(sN, nz, max(1, round(nc.Fraction * nz))));
        gain(noisyIdx) = nc.Boost;
    end
    if ~isempty(opts.NoiseModel)
        sN = RandStream('mt19937ar', 'Seed', site + 4);
        nmod = opts.NoiseModel;
        iRec = randi(RandStream('mt19937ar', 'Seed', site + 5), numel(nmod.Fractions));      % one recording of the model per simulated recording (stream Seed+5)
        fr = nmod.Fractions(iRec);  ra = nmod.RecordingRatios(iRec);
        noiseModelUsed = struct('Recording', iRec, 'Fraction', fr, 'Ratio', ra);
        if fr > 0 && ra > 1                                               % fixed noisy channels as measured in that recording (the simulated fibre makes the ordinary spread by itself, from fading)
            noisyIdx = sort(randperm(sN, nz, max(1, round(fr * nz))));
            gain(noisyIdx) = single(ra);
        end
        fgrid = (0:Np-1) * dev.PulseRate / Np;  fgrid = min(fgrid, dev.PulseRate - fgrid);
        Sm = @(g) (g <= nmod.fs/2) .* max(interp1(nmod.Freq, nmod.Shape, min(max(g, nmod.Freq(1)), nmod.Freq(end))), 0);   % measured shape, zero above the model's Nyquist
        shapeNew = Sm(fgrid);
        if ~opts.AntiAlias && dev.PulseRate < nmod.fs * (1 - 1e-6)                       % no filter before sampling: what lies above the new Nyquist frequency folds back
            for kf = 1:ceil(nmod.fs / dev.PulseRate) + 1
                shapeNew = shapeNew + Sm(kf * dev.PulseRate + fgrid) + Sm(kf * dev.PulseRate - fgrid);
            end
        end
        H = sqrt(shapeNew);
        H = H / sqrt(mean(H.^2));
        n = ifft(fft(n, [], 2) .* single(H), [], 2);
    end
    E  = E + levelScale * sqrt(dev.NoisePower/2) * (gain .* n);
end

rec.NoisyChannels = noisyIdx;
rec.NoiseModelUsed = noiseModelUsed;
rec.NoiseAdapted = noiseAdapted;
rec.field = E;
rec.z     = dev.Z;
rec.t     = t;
rec.truth = truth;
rec.dev   = dev;
rec.Seed  = opts.Seed;
rec.Version = dasim.version();      % version, input events and all options are stored: dasim.reproduce repeats the recording from them
rec.Events = events;
rec.Options = opts;
rec.SiteSeed = site;
rec.Duration = Np / dev.PulseRate;
rec.StartDistance = opts.StartDistance;
rec.Noise = opts.Noise;
if opts.Verbose
    fprintf('simulate: done in %.1f s\n', toc(tStart));
end
end

function r = ternary(c, a, b)
if c, r = a; else, r = b; end
end

function f = eventTones(e)
% frequencies [Hz] of the tones of an event: the sine frequency, and the ring, engine and sway frequencies of the typed events
f = [];
if strcmp(char(e.Type), 'sine'), f = e.Frequency; end
if ~ismember(string(e.Type), ["walking" "running" "digging" "climbing" "vehicle" "vehicle_static" "animal"]), return, end
q = dasim.internal.eventParams(e.Type).Default;
if isfield(e, 'Params') && isstruct(e.Params)
    for n = fieldnames(e.Params).'
        q.(n{1}) = e.Params.(n{1});
    end
end
for n = ["RingFrequency" "EngineFrequency" "SwayFrequency"]
    if isfield(q, n), f(end+1) = q.(n); end %#ok<AGROW>
end
end
