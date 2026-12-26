function hit = detect(out, opts)
%DASIM.DETECT  Strongest event in a processed recording: position and detection score.
%
%   hit = dasim.detect(out)
%   hit = dasim.detect(out, Band=[8 200], EdgeChannels=8, Smooth=5)
%   hit = dasim.detect(out, Threshold=cal.Threshold)        cal from dasim.calibrateThreshold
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
%   threshold for a chosen false-alarm rate from dasim.calibrateThreshold, with the same device, Duration,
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
%     Baseline=base       from dasim.channelBaseline(earlier quiet recordings of the same channels): the band energy of each channel (of each block with
%                         BlockSeconds) is divided by that channel's quiet energy base.E0 (floored at 1 % of the median over channels, [ASSUMED]) before the score is
%                         made. Does not hide an event that fills the recording, because the quiet level was recorded before. Errors dasim:detect:baselineMismatch
%                         if the number of channels, the sampling rate, the band or the channel positions differ. Rules: validation/BASELINE_RULES.md.
%     EdgePad=true        band-pass after a mirror reflection of 1 s at both ends of the recording (default false; use EdgePad=true for recorded data, which drift). The FFT band-pass treats a record as
%                         periodic; a drift between the first and last sample is a jump that adds energy to the first and last block (with BlockSeconds the
%                         best block was the first or the last one in 27 % of the labelled real windows, 38 % of the quiet ones; chance 12.5 %).
%                         Does not change the result when the data have no drift (white noise). validation/EDGE_RESULTS.md.
%     Evidence="ratio"   (needs BlockSeconds) the score of the study in validation/FROZEN.md: Z = log((E/E0)/median over the cable of the same block), smoothed over
%                         Smooth channels, score = max over channels and blocks (a max of a log, not of a ratio: scores are not comparable with Evidence="classic")
%                         The frozen setting (ratio, Band [2 200], BlockSeconds 0.5, Persist 5, four zone thresholds) is an OPTION, not the default: it did not improve the final test on measured recordings (validation/FINAL_RESULTS.md).
%     Persist=n           with Evidence="ratio": mean of Z over n neighbouring blocks before the maximum (neighbouring blocks must agree); default 1 = off
%     MirrorSum=s         with Evidence="ratio", for cables that return along their own route: Z(c) and Z(s - c) are added (divided by sqrt 2). Most cables have no
%                         second copy: leave empty. (validation/MIRROR_RESULTS.md)
%     Alarms=true         (needs BlockSeconds) return a list of several alarms instead of one answer: a struct array (column) with position [m], score, time [s], channel, Block, BlockRange, rank,
%                         strongest first; empty if none. Score Z = log(E / local median of E over +-LocalWindow of the same block), smoothed over Smooth channels. Threshold (one number on Z)
%                         keeps the alarms above it, without Threshold the MaxAlarms strongest are returned. On the Brno recordings the first three alarms found 0.61 of the events within 10 m
%                         against 0.31 for random alarms (validation/MULTI_ALARM_RESULTS.md); one cable, recordings seen during development.
%     LocalWindow=w       (50 m) half-width of the local median for Alarms.   MinSeparation=d (10 m) minimum distance of two alarms.   MaxAlarms=n (5).
%     Threshold may be a vector: one threshold per equal zone of the cable (the zone of the maximum decides).  None of this is a default; on the final
%                         recordings of validation/FINAL_RESULTS.md the ratio evidence did not find more events than the classic score.
%   hit.Block (best block, only with BlockSeconds)
%
%   hit.position [m] (out.z of the maximum)   hit.score   hit.channel (index in out.z)
%   hit.detected (true/false, or [] without Threshold)   hit.Threshold
%   hit.E [m^2] band energy per channel       hit.Band, hit.EdgeChannels, hit.Smooth
%
%   Example
%     out = dasim.process(dasim.simulate(dasim.device("generic", FiberLength=300, PulseRate=1000), dasim.event("walking", Position=120), Duration=2, Seed=1));
%     hit = dasim.detect(out);  disp([hit.position hit.score])
%
%   LIMITS. One event per recording (the strongest); the score is a ratio and has no unit; no claim is made that it works on every cable. validation/FINAL_RESULTS.md reports how it did on recordings with known events, with its limits.
%
%   See also dasim.evaluate, dasim.calibrateThreshold, dasim.channelBaseline, dasim.checkQuiet, dasim.comparePath.

arguments
    out (1,1) struct
    opts.Band = [8 200]
    opts.EdgeChannels (1,1) double {mustBeNonnegative, mustBeInteger} = 8
    opts.Smooth (1,1) double {mustBePositive, mustBeInteger} = 5
    opts.Threshold double = []
    opts.BlockSeconds (1,1) double {mustBeNonnegative} = 0
    opts.Pool (1,1) string {mustBeMember(opts.Pool, ["max" "mean"])} = "max"
    opts.Normalize (1,1) logical = false
    opts.Baseline = []
    opts.EdgePad (1,1) logical = false
    opts.Evidence (1,1) string {mustBeMember(opts.Evidence, ["classic" "ratio"])} = "classic"
    opts.Persist (1,1) double {mustBePositive, mustBeInteger} = 1
    opts.MirrorSum double = []
    opts.Alarms (1,1) logical = false
    opts.LocalWindow (1,1) double {mustBePositive} = 50
    opts.MinSeparation (1,1) double {mustBePositive} = 10
    opts.MaxAlarms (1,1) double {mustBePositive, mustBeInteger} = 5
end
if opts.Normalize && opts.BlockSeconds == 0
    error('dasim:detect:normalizeNeedsBlocks', 'Normalize needs BlockSeconds (the background of a channel is the median of its block energies).');
end
if ~all(isfield(out, {'dL', 'z', 'fs'}))
    error('dasim:detect:badInput', 'Input must be a recording: the output of dasim.process or dasim.importRecording (a struct with dL, z and fs). Run  out = dasim.process(rec)  first.');
end
if ~all(isfinite(out.dL), 'all')
    error('dasim:detect:nonFinite', 'The recording contains %d NaN or Inf values (first at channel %d, sample %d). Remove or repair them first (for example by cutting that part out); the detector does not guess.', nnz(~isfinite(out.dL)), find(any(~isfinite(out.dL), 2), 1), find(any(~isfinite(out.dL), 1), 1));
end
if ~(isnumeric(opts.Band) && isequal(size(opts.Band), [1 2]) && all(isfinite(opts.Band)) && all(opts.Band > 0))
    error('dasim:detect:badBand', 'Band must be two positive numbers [low high] in Hz, for example Band=[8 200].');
end
if opts.Band(1) >= opts.Band(2)
    error('dasim:detect:badBand', 'Band must be [low high] in Hz with low < high; got [%g %g]. Example: Band=[8 200].', opts.Band(1), opts.Band(2));
end
if ~isempty(opts.Threshold) && ~(isvector(opts.Threshold) && isreal(opts.Threshold) && all(isfinite(opts.Threshold)) && all(opts.Threshold > 0))
    error('dasim:detect:badThreshold', 'Threshold must be one positive number (from dasim.calibrateThreshold), or a vector with one positive number per zone of the cable.');
end
if opts.Evidence == "classic" && numel(opts.Threshold) > 1
    error('dasim:detect:badThreshold', 'A vector Threshold (one per zone of the cable) belongs to Evidence="ratio". Give one number, or add Evidence="ratio" and BlockSeconds=0.5.');
end
if opts.Evidence == "classic" && (opts.Persist > 1 || ~isempty(opts.MirrorSum))
    error('dasim:detect:needsRatio', 'Persist and MirrorSum belong to Evidence="ratio". Add Evidence="ratio" (and BlockSeconds=0.5), or remove them.');
end
if opts.Alarms && opts.BlockSeconds == 0
    error('dasim:detect:alarmsNeedBlocks', 'Alarms=true works on short blocks. Add BlockSeconds=0.5.');
end
if opts.Alarms && numel(opts.Threshold) > 1
    error('dasim:detect:badThreshold', 'With Alarms=true the Threshold is one number (on the alarm score Z).');
end
if opts.Evidence == "ratio" && opts.BlockSeconds == 0
    error('dasim:detect:ratioNeedsBlocks', 'Evidence="ratio" works on short blocks. Add BlockSeconds=0.5.');
end
nCh = size(out.dL, 1);
baseE0 = [];
if ~isempty(opts.Baseline)
    bs = opts.Baseline;
    if ~(isstruct(bs) && isscalar(bs) && all(isfield(bs, {'E0', 'Floor', 'Band', 'fs', 'z'})))
        error('dasim:detect:badBaseline', 'Baseline must come from dasim.channelBaseline. Make it with  base = dasim.channelBaseline(quietRecordings)  and pass Baseline=base.');
    end
    if numel(bs.E0) ~= nCh
        error('dasim:detect:baselineMismatch', 'The baseline has %d channels, the recording has %d.', numel(bs.E0), nCh);
    end
    if abs(bs.fs - out.fs) > 1e-6 * out.fs
        error('dasim:detect:baselineMismatch', 'The baseline was made at %.6g Hz, the recording has %.6g Hz.', bs.fs, out.fs);
    end
    if any(abs(bs.Band - opts.Band) > 1e-9)
        error('dasim:detect:baselineMismatch', 'The baseline band %s Hz differs from the detection band %s Hz.', mat2str(bs.Band), mat2str(opts.Band));
    end
    if nCh > 1 && max(abs(bs.z(:).' - out.z(:).')) > 0.01 * median(diff(out.z(:)))
        error('dasim:detect:baselineMismatch', 'The baseline has other channel positions than the recording.');
    end
    baseE0 = max(bs.E0(:).', bs.Floor * median(bs.E0));
end
ed  = opts.EdgeChannels;
if nCh <= 2*ed + opts.Smooth
    error('dasim:detect:tooFewChannels', '%d channels are too few for %d edge channels on each side.', nCh, ed);
end

% band energy per channel, in blocks of channels to keep memory small
E = zeros(1, nCh);
blk = 500;
for i0 = 1:blk:nCh
    ii = i0:min(i0 + blk - 1, nCh);
    Xf = dasim.internal.bandpassPadded(double(out.dL(ii, :)), out.fs, opts.Band, opts.EdgePad);
    E(ii) = mean(Xf.^2, 2).';
end
ok = (ed + 1):(nCh - ed);
blockBest = [];
if opts.BlockSeconds == 0
    En = E;  if ~isempty(baseE0), En = E ./ baseE0; end
    Es = movmean(En, opts.Smooth);
    [mx, k] = max(Es(ok));
    sc = mx / median(En);
else
    nb = round(opts.BlockSeconds * out.fs);
    nK = floor(size(out.dL, 2) / nb);
    if nb < 2 || nK < 1
        error('dasim:detect:badBlock', 'BlockSeconds %g is shorter than 2 samples or longer than the recording.', opts.BlockSeconds);
    end
    Eb = zeros(nCh, nK);
    for i0 = 1:blk:nCh
        ii = i0:min(i0 + blk - 1, nCh);
        Xf = dasim.internal.bandpassPadded(double(out.dL(ii, 1:nb*nK)), out.fs, opts.Band, opts.EdgePad);
        Eb(ii, :) = squeeze(mean(reshape(Xf.^2, numel(ii), nb, nK), 2));
    end
    if ~isempty(baseE0)
        Eb = Eb ./ baseE0(:);
    end
    if opts.Alarms
        sp = median(diff(out.z(:)));
        P = struct('LocalWindow', max(1, round(opts.LocalWindow / sp)), 'Smooth', opts.Smooth, 'Persist', opts.Persist, 'MinSep', max(1, round(opts.MinSeparation / sp)), ...
                   'Threshold', opts.Threshold, 'MaxAlarms', opts.MaxAlarms, 'Join', 5, 'Edge', ed);
        Al = dasim.internal.alarmsFromBlocks(Eb, P);
        if isempty(Al)
            hit = struct('position', {}, 'score', {}, 'time', {}, 'channel', {}, 'Block', {}, 'BlockRange', {}, 'rank', {});
        else
            pz = out.z(vertcat(Al.channel));
            hit = struct('position', num2cell(pz(:).'), 'score', {Al.score}, 'time', num2cell((([Al.block] - 0.5) * nb / out.fs)), 'channel', {Al.channel}, ...
                         'Block', {Al.block}, 'BlockRange', {Al.blockRange}, 'rank', num2cell(1:numel(Al)));
        end
        hit = hit(:);
        return
    end
    if opts.Normalize
        bg = median(Eb, 2);
        bg = max(bg, 0.01 * median(bg));
        Eb = Eb ./ bg;
    end
    if opts.Evidence == "ratio"
        % evidence field Z = log((E / E0) / median over the cable of the same block); optional two-copy sum, smoothing over Smooth channels, mean over Persist blocks; score = max
        Z = log(Eb ./ median(Eb, 1) + 1e-12);
        if ~isempty(opts.MirrorSum)
            pc = opts.MirrorSum - (1:nCh).';  has = pc >= 1 & pc <= nCh;
            Z(has, :) = (Z(has, :) + Z(pc(has), :)) / sqrt(2);
        end
        Z = movmean(Z, opts.Smooth, 1);
        if opts.Persist > 1, Z = movmean(Z, opts.Persist, 2); end
        [mz, iz] = max(Z(ok, :), [], 1);  [sc, blockBest] = max(mz);  k = iz(blockBest);
    else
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
end

hit.position = out.z(ok(k));
hit.score    = sc;
hit.channel  = ok(k);
if ~isempty(blockBest), hit.Block = blockBest; end
hit.E        = E;
hit.Band     = opts.Band;
hit.EdgeChannels = ed;
hit.Smooth   = opts.Smooth;
hit.Baseline = ~isempty(baseE0);
hit.Threshold = opts.Threshold;
hit.detected  = [];
if ~isempty(opts.Threshold)
    nzn = numel(opts.Threshold);  zn = min(nzn, 1 + floor((hit.channel - 1) / (nCh / nzn)));      % zone of the cable of the maximum
    hit.detected = hit.score > opts.Threshold(zn);
end
end
