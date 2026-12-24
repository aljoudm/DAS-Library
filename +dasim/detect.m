function hit = detect(out, opts)
%DASIM.DETECT  Strongest event in a processed recording: position and detection score.
%
%   hit = dasim.detect(out)
%   hit = dasim.detect(out, Band=[8 200], EdgeChannels=8, Smooth=5)
%   hit = dasim.detect(out, Threshold=cal.Threshold)        cal from dasim.calibrate
%
%   Adapted from full-das das_detect.m, with a true FFT band-pass (base MATLAB) instead of
%   butter/filtfilt. Steps:
%     1) band-pass dL(t) of every channel to Band [Hz] (default 8-200 Hz); this suppresses the
%        broadband receiver noise, because the events are narrow-band;
%     2) E(z) = mean square of the filtered dL over the recording;
%     3) moving mean of E over Smooth channels (default 5);
%     4) score = max of that mean over the channels, with EdgeChannels (default 8) ignored at each end,
%        divided by median(E): a recording without event gives a few; an event raises it.
%   Version 0.1 returns only the strongest event.
%
%   MOVING EVENTS. detect returns ONE position: the channel with the largest energy summed over the whole recording. For a source that
%   moves (dasim.event Speed > 0) that is a point of its path, not its position at a given time: a source of constant power gives a
%   flat energy along the path, so the maximum can be anywhere on it (typically within the path, up to half the path length
%   Speed*Duration/2 from the position at mid-recording). Compare hit.position with the path, not with truth.Position:
%   dasim.comparePath(hit, rec.truth) gives the distance to the path and to the energy-weighted path position.
%
%   Without a Threshold the function ALWAYS returns a position, even when there is no event, and
%   hit.detected is empty (never true). With Threshold, hit.detected = (hit.score > Threshold). Get a
%   threshold for a chosen false-alarm rate from dasim.calibrate, with the same device, Duration,
%   StartDistance and detect options.
%
%   The pulse rate must reach twice the upper band edge (400 Hz for the default band): otherwise a
%   clear error is raised (the original silently clipped the band edge instead).
%
%   OPTIONS FOR REAL RECORDINGS (all off by default; the default result is exactly the one described above). Rules: validation/DETECTOR_V2_RULES.md.
%     BlockSeconds=0.5    short windows: the energy of every channel in blocks of this length (instead of one mean over the recording)
%     Pool="max"|"mean"   how the blocks are combined: "max" scores every block (max of the smoothed channel profile / its median) and takes the
%                         best block, its position too (looks for energy that changes in time); "mean" averages the blocks first
%     Normalize=true      divide the energy of each channel by its own background b(c) = median over the blocks (floored at 1 % of the median over
%                         channels, [ASSUMED]), so channels that are always loud do not win. CAUTION: an event that fills the whole recording
%                         raises the median of its own channels and can be hidden by this. Needs BlockSeconds.
%   hit.Block (best block, only with BlockSeconds)
%
%   hit.position [m] (out.z of the maximum)   hit.score   hit.channel (index in out.z)
%   hit.detected (true/false, or [] without Threshold)   hit.Threshold
%   hit.E [m^2] band energy per channel       hit.Band, hit.EdgeChannels, hit.Smooth

arguments
    out (1,1) struct
    opts.Band (1,2) double {mustBePositive} = [8 200]
    opts.EdgeChannels (1,1) double {mustBeNonnegative, mustBeInteger} = 8
    opts.Smooth (1,1) double {mustBePositive, mustBeInteger} = 5
    opts.Threshold double = []
    opts.BlockSeconds (1,1) double {mustBeNonnegative} = 0
    opts.Pool (1,1) string {mustBeMember(opts.Pool, ["max" "mean"])} = "max"
    opts.Normalize (1,1) logical = false
end
if opts.Normalize && opts.BlockSeconds == 0
    error('dasim:detect:normalizeNeedsBlocks', 'Normalize needs BlockSeconds (the background of a channel is the median of its block energies).');
end
if ~all(isfield(out, {'dL', 'z', 'fs'}))
    error('dasim:detect:badInput', 'Input must be the output of dasim.process.');
end
if opts.Band(1) >= opts.Band(2)
    error('dasim:detect:badBand', 'Band must be [low high] with low < high.');
end
if ~isempty(opts.Threshold) && ~(isscalar(opts.Threshold) && isreal(opts.Threshold) && isfinite(opts.Threshold) && opts.Threshold > 0)
    error('dasim:detect:badThreshold', 'Threshold must be one positive number (from dasim.calibrate).');
end
nCh = size(out.dL, 1);
ed  = opts.EdgeChannels;
if nCh <= 2*ed + opts.Smooth
    error('dasim:detect:tooFewChannels', '%d channels are too few for %d edge channels on each side.', nCh, ed);
end

% band energy per channel, in blocks of channels to keep memory small
E = zeros(1, nCh);
blk = 500;
for i0 = 1:blk:nCh
    ii = i0:min(i0 + blk - 1, nCh);
    Xf = dasim.internal.bandpass(double(out.dL(ii, :)), out.fs, opts.Band, 2);
    E(ii) = mean(Xf.^2, 2).';
end
ok = (ed + 1):(nCh - ed);
blockBest = [];
if opts.BlockSeconds == 0
    Es = movmean(E, opts.Smooth);
    [mx, k] = max(Es(ok));
    sc = mx / median(E);
else
    nb = round(opts.BlockSeconds * out.fs);
    nK = floor(size(out.dL, 2) / nb);
    if nb < 2 || nK < 1
        error('dasim:detect:badBlock', 'BlockSeconds %g is shorter than 2 samples or longer than the recording.', opts.BlockSeconds);
    end
    Eb = zeros(nCh, nK);
    for i0 = 1:blk:nCh
        ii = i0:min(i0 + blk - 1, nCh);
        Xf = dasim.internal.bandpass(double(out.dL(ii, 1:nb*nK)), out.fs, opts.Band, 2);
        Eb(ii, :) = squeeze(mean(reshape(Xf.^2, numel(ii), nb, nK), 2));
    end
    if opts.Normalize
        bg = median(Eb, 2);
        bg = max(bg, 0.01 * median(bg));
        Eb = Eb ./ bg;
    end
    if opts.Pool == "mean"
        Eb = mean(Eb, 2);
    end
    sk = zeros(1, size(Eb, 2));  kk = zeros(1, size(Eb, 2));
    for b = 1:size(Eb, 2)
        Esb = movmean(Eb(:, b).', opts.Smooth);
        [m1, k1] = max(Esb(ok));
        sk(b) = m1 / median(Eb(:, b));  kk(b) = k1;
    end
    [sc, blockBest] = max(sk);
    k = kk(blockBest);
end

hit.position = out.z(ok(k));
hit.score    = sc;
hit.channel  = ok(k);
if ~isempty(blockBest), hit.Block = blockBest; end
hit.E        = E;
hit.Band     = opts.Band;
hit.EdgeChannels = ed;
hit.Smooth   = opts.Smooth;
hit.Threshold = opts.Threshold;
hit.detected  = [];
if ~isempty(opts.Threshold)
    hit.detected = hit.score > opts.Threshold;
end
end
