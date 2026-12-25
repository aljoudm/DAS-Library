function nm = noiseFromRecording(rec, opts)
%DASIM.NOISEFROMRECORDING  Noise model measured from a QUIET recording; dasim.simulate(..., NoiseModel=nm) can use it.
%
%   nm = dasim.noiseFromRecording(out)                 out from dasim.importRecording (or dasim.process)
%   nm = dasim.noiseFromRecording({out1, out2})        several quiet recordings of the same kind (cell array): pooled
%   rec = dasim.simulate(dev, ev, Seed=5, NoiseModel=nm)
%
%   WHAT IS MEASURED (per recording, band-passed to Band, default [8 0.4*fs] Hz; the mean of every channel removed)
%     Level        median over channels of the rms in the band, in the units of the recording (nm.Units; "unknown" stays "unknown")
%     Ratios       rms of every channel divided by Level: the empirical spread of noise level along the fibre (fixed noisy channels included)
%     NoisyFraction, NoisyRatio   channels whose log-rms lies more than 3 robust sigmas (1.4826 MAD of log rms) above the median of log rms
%                  [ASSUMED rule]; the fraction of them and their median ratio. Used by simulate.
%     Freq, Shape  power spectrum of the dL signal (median over the channels that are not noisy), normalised to mean 1 over Freq: the SHAPE only
%   WHAT simulate DOES WITH IT: a fraction NoisyFraction of the channels, chosen once (stream Seed+4, fixed for the whole recording), gets a noise
%   amplitude NoisyRatio times larger; the receiver noise is coloured in time with sqrt(Shape) (total power unchanged). The ordinary spread of the level
%   along the fibre is NOT copied from Ratios: the simulated fibre already makes it (fading of the backscatter); copying it would count it twice
%   (first version, see validation/NOISE_MODEL_RESULTS.md). The absolute level is
%   the device's own unless simulate(..., MatchLevel=true), which needs Units="m" and a known gauge equal to the device's (clear error otherwise).
%
%   WHAT IT CANNOT SEPARATE. The measured quantity is everything in a quiet recording: receiver noise, laser phase noise, wind, traffic far away, a
%   person walking out of the labelled windows, interrogator drifts. They are one number per channel and one spectrum here. In particular:
%   (1) unlabelled real activity inside the "quiet" recording is counted as noise (the model is then a little too loud and too spiky);
%   (2) noise that is correlated between neighbouring channels or moves along the fibre is treated as independent per channel and stationary;
%   (3) a channel that was noisy only during part of the recording looks like a milder noisy channel for all of it;
%   (4) the spectrum is that of the signal after the device's own gauge and processing, so it is only valid for a simulated device with the
%       same sampling rate, channel spacing and gauge (simulate checks sampling rate and spacing, and the gauge when it is known);
%   (5) the absolute level is only transferable if the unit is known; with unknown units only the SHAPE along the fibre and in frequency is used;
%   (6) recordings are pooled: if noisy channels exist in some recordings only, the pooled model puts them into every simulated recording (on Brno
%       this made the detector scores of simulated windows 2 to 10 times larger than those of real quiet windows, see NOISE_MODEL_RESULTS.md).
%
%   nm.fs, nm.ChannelSpacing, nm.GaugeLength, nm.Units, nm.Band, nm.Level, nm.Ratios, nm.NoisyFraction, nm.NoisyRatio, nm.Freq, nm.Shape,
%   nm.NumRecordings, nm.NumChannelsMeasured, nm.Duration, nm.Cannot (text of the list above)

arguments
    rec
    opts.Band (1,2) double = [NaN NaN]
end
if isstruct(rec), rec = {rec}; end
if ~iscell(rec) || isempty(rec), error('dasim:noiseFromRecording:badInput', 'Give a recording (struct) or a cell array of recordings from dasim.importRecording.'); end
o1 = rec{1};
for i = 1:numel(rec)
    o = rec{i};
    if ~(isstruct(o) && all(isfield(o, {'dL', 'z', 'fs'})))
        error('dasim:noiseFromRecording:badInput', 'Recording %d is not from dasim.importRecording or dasim.process.', i);
    end
    if abs(o.fs - o1.fs) > 1e-9 * o1.fs || abs(o.z(2) - o.z(1) - (o1.z(2) - o1.z(1))) > 1e-6 * (o1.z(2) - o1.z(1))
        error('dasim:noiseFromRecording:mixed', 'Recordings must share the sampling rate and the channel spacing.');
    end
end
fs = o1.fs;  sp = o1.z(2) - o1.z(1);
band = opts.Band;  if any(isnan(band)), band = [8 0.4 * fs]; end
if band(1) >= band(2) || band(2) > fs/2
    error('dasim:noiseFromRecording:badBand', 'Band must be [low high] with low < high <= fs/2 = %g Hz.', fs/2);
end
units = "unknown";  gauge = "unknown";
if isfield(o1, 'Units'), units = o1.Units; else, units = "m"; end        % a dasim.process output is in metres
if isfield(o1, 'GaugeLength'), gauge = o1.GaugeLength; elseif isfield(o1, 'dev') && isfield(o1.dev, 'GaugeLength'), gauge = o1.dev.GaugeLength; end

nF = 64;  edges = linspace(0, fs/2, nF + 1);
rmsAll = [];  P = [];  nT = 0;  dur = 0;
for i = 1:numel(rec)
    o = rec{i};
    if isfield(o, 'Units') && o.Units ~= units, error('dasim:noiseFromRecording:mixed', 'Recordings are in different units.'); end
    [r, f, psd] = dasim.internal.noiseStats(o.dL, fs, band);
    rmsAll = [rmsAll; r];                                                  %#ok<AGROW>
    pb = zeros(size(psd, 1), nF);
    for b = 1:nF, pb(:, b) = mean(psd(:, f >= edges(b) & f < edges(b + 1) + (b == nF) * 1), 2); end
    P = [P; pb];                                                           %#ok<AGROW>
    nT = nT + size(o.dL, 2);  dur = dur + size(o.dL, 2) / fs;
end
if any(~(rmsAll > 0)), error('dasim:noiseFromRecording:flat', 'A channel has zero noise: the recording is not usable (constant channel).'); end
lr = log(rmsAll);  m = median(lr);  s = 1.4826 * median(abs(lr - m));
noisy = lr > m + 3 * s;
Level = median(rmsAll);
ok = ~noisy;
shape = median(P(ok, :), 1);
shape = shape / mean(shape);

nm.fs = fs;  nm.ChannelSpacing = sp;  nm.GaugeLength = gauge;  nm.Units = units;  nm.Band = band;
nm.Level = Level;
nm.Ratios = sort(rmsAll(:)' / Level);
nm.NoisyFraction = mean(noisy);
if any(noisy), nm.NoisyRatio = median(rmsAll(noisy)) / Level; else, nm.NoisyRatio = NaN; end
nm.Freq = (edges(1:end-1) + edges(2:end)) / 2;
nm.Shape = shape;
nm.NumRecordings = numel(rec);  nm.NumChannelsMeasured = numel(rmsAll);  nm.Duration = dur;
nm.Cannot = ["unlabelled activity in the 'quiet' recording is counted as noise"; "noise correlated between channels or moving along the fibre is treated as independent and stationary"; ...
             "a channel noisy only part of the time looks mildly noisy all the time"; "valid only for the same sampling rate, channel spacing and gauge"; "absolute level transferable only with known units"; "pooled noisy channels are put into every simulated recording"];
end
