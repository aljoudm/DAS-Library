function nm = noiseFromRecording(rec, opts)
%DASIM.NOISEFROMRECORDING  Noise model measured from QUIET recordings; dasim.simulate(..., NoiseModel=nm) can use it.
%
%   nm = dasim.noiseFromRecording(out)                         out from dasim.importRecording (or dasim.process)
%   nm = dasim.noiseFromRecording({out1, out2, ...})           several quiet recordings (cell array)
%   nm = dasim.noiseFromRecording(windows, Group=[1 1 2 2 3])  windows that belong together (same recording file) share a number
%   rec = dasim.simulate(dev, ev, Seed=5, NoiseModel=nm)
%
%   EdgePad (default true; use true for recorded data, which drift): the record is extended by 1 s of mirror reflection at both ends before the band-pass and the spectrum, because the FFT
%   band-pass treats a record as periodic and a drift adds energy at the ends (validation/EDGE_RESULTS.md).
%
%   Everything is measured INSIDE each recording (each group of windows), band-passed to Band (default [8 0.4*fs] Hz), the mean of each channel removed:
%     level     median over channels of the rms in the band: only used to compare channels of the SAME window; a louder recording is not "noisy"
%     noisy     channels whose log-rms lies more than 3 robust sigmas (1.4826 MAD of log rms) above the median of log rms of their own window [ASSUMED rule]
%     Fractions fraction of noisy channels, one per recording (group)        RecordingRatios  median rms of the noisy channels / level, one per recording
%     Freq, Shape  spectrum shape: median over the not-noisy channels, normalised to mean 1 over Freq for each recording, then the median over recordings
%     Level     median over recordings of the level (units of the recording); used only by simulate(MatchLevel=true)
%   WHAT simulate DOES WITH IT: it draws ONE recording of the model (separate stream Seed+5) and takes its fraction and ratio: that fraction of the channels,
%   chosen once (stream Seed+4, fixed for the whole simulated recording), gets a noise amplitude "ratio" times larger. The receiver noise is coloured in time
%   with sqrt(Shape) (total power unchanged). The ordinary spread of the level along the fibre is NOT copied: the simulated fibre makes it itself (fading).
%   The absolute level is the device's own unless simulate(..., MatchLevel=true) (needs Units="m" and a known gauge equal to the device's).
%   Version history: validation/NOISE_MODEL_RESULTS.md (v1 copied the spread; v2 pooled the recordings before removing each one's level; this is v3).
%
%   WHAT IT CANNOT SEPARATE. The measured quantity is everything in a quiet recording: receiver noise, laser phase noise, wind, far traffic, a person walking
%   outside the labelled windows, interrogator drifts. In particular:
%   (1) unlabelled real activity inside the "quiet" recording is counted as noise;
%   (2) noise correlated between neighbouring channels or moving along the fibre is treated as independent per channel and stationary;
%   (3) a channel noisy only during part of the recording looks mildly noisy all the time;
%   (4) valid for the same sampling rate, channel spacing and gauge (simulate checks rate and spacing; AdaptNoise relaxes it for justified cases);
%   (5) the absolute level is only transferable if the unit is known;
%   (6) with few recordings the fractions per recording are few numbers: the model can only reproduce what those recordings showed.
%
%   nm.fs, nm.ChannelSpacing, nm.GaugeLength, nm.Units, nm.Band, nm.Level, nm.Fractions, nm.RecordingRatios, nm.NoisyFraction (mean of Fractions),
%   nm.NoisyRatio (median of the ratios of recordings that have noisy channels, NaN if none), nm.Freq, nm.Shape, nm.NumRecordings, nm.NumWindows,
%   nm.NumChannelsMeasured, nm.Duration, nm.AntiAliased (true if the data were low-passed below their Nyquist frequency: the measured spectrum then has no energy
%   near fs/2), nm.Cannot
%
%   Example
%     nm = dasim.noiseFromRecording(dasim.importRecording(1e-9*randn(100, 4000), SamplingRate=500, ChannelSpacing=1));
%
%   See also dasim.simulate, dasim.checkQuiet, dasim.channelBaseline.

arguments
    rec
    opts.Band (1,2) double = [NaN NaN]
    opts.Group double = []
    opts.EdgePad (1,1) logical = true
end
if isstruct(rec), rec = {rec}; end
if ~iscell(rec) || isempty(rec), error('dasim:noiseFromRecording:badInput', 'Give a recording (struct) or a cell array of recordings from dasim.importRecording.'); end
nW = numel(rec);
grp = opts.Group(:).';
if isempty(grp), grp = 1:nW; end
if numel(grp) ~= nW, error('dasim:noiseFromRecording:badGroup', 'Group needs one number per window (%d given, %d windows).', numel(grp), nW); end
o1 = rec{1};
for i = 1:nW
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
units = "m";  if isfield(o1, 'Units'), units = o1.Units; end            % a dasim.process output is in metres
gauge = "unknown";
if isfield(o1, 'GaugeLength'), gauge = o1.GaugeLength; elseif isfield(o1, 'dev') && isfield(o1.dev, 'GaugeLength'), gauge = o1.dev.GaugeLength; end

nF = 64;  edges = linspace(0, fs/2, nF + 1);
groups = unique(grp, 'stable');  nG = numel(groups);
frac = zeros(1, nG);  ratio = ones(1, nG);  lev = zeros(1, nG);  shp = zeros(nG, nF);
nCh = 0;  dur = 0;
for g = 1:nG
    idx = find(grp == groups(g));
    nNoisy = 0;  nAll = 0;  rNoisy = [];  levs = [];  P = [];
    for i = idx
        o = rec{i};
        if isfield(o, 'Units') && o.Units ~= units, error('dasim:noiseFromRecording:mixed', 'Recordings are in different units (%s and %s). Convert them to one unit (dasim.importRecording Units=...) before measuring the noise model.', string(units), string(o.Units)); end
        [r, f, psd] = dasim.internal.noiseStats(o.dL, fs, band, opts.EdgePad);
        if any(~(r > 0)), error('dasim:noiseFromRecording:flat', 'A channel has zero noise: the recording is not usable (constant channel).'); end
        l0 = median(r);  lr = log(r);  m = median(lr);  s = 1.4826 * median(abs(lr - m));
        noisy = lr > m + 3 * s;
        nNoisy = nNoisy + sum(noisy);  nAll = nAll + numel(r);  rNoisy = [rNoisy; r(noisy) / l0]; %#ok<AGROW>
        levs(end+1) = l0; %#ok<AGROW>
        pb = zeros(size(psd, 1), nF);
        for b = 1:nF, pb(:, b) = mean(psd(:, f >= edges(b) & f < edges(b + 1) + (b == nF)), 2); end
        P = [P; pb(~noisy, :)]; %#ok<AGROW>
        nCh = nCh + numel(r);  dur = dur + size(o.dL, 2) / fs;
    end
    frac(g) = nNoisy / nAll;
    if ~isempty(rNoisy), ratio(g) = median(rNoisy); end
    lev(g) = median(levs);
    sh = median(P, 1);  shp(g, :) = sh / mean(sh);
end
shape = median(shp, 1);  shape = shape / mean(shape);

nm.fs = fs;  nm.ChannelSpacing = sp;  nm.GaugeLength = gauge;  nm.Units = units;  nm.Band = band;
nm.Level = median(lev);
nm.Fractions = frac;  nm.RecordingRatios = ratio;
nm.NoisyFraction = mean(frac);
hasN = frac > 0;
if any(hasN), nm.NoisyRatio = median(ratio(hasN)); else, nm.NoisyRatio = NaN; end
nm.Freq = (edges(1:end-1) + edges(2:end)) / 2;
nm.Shape = shape;
nm.NumRecordings = nG;  nm.NumWindows = nW;  nm.NumChannelsMeasured = nCh;  nm.Duration = dur;
nm.AntiAliased = shape(end) < 0.05 * max(shape);
nm.Cannot = ["unlabelled activity in the 'quiet' recording is counted as noise"; "noise correlated between channels or moving along the fibre is treated as independent and stationary"; ...
             "a channel noisy only part of the time looks mildly noisy all the time"; "valid for the same sampling rate, channel spacing and gauge unless AdaptNoise is used"; ...
             "absolute level transferable only with known units"; "only as many noisy-channel patterns as there are recordings"];
end
