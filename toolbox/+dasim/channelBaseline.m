function base = channelBaseline(quiet, opts)
%DASIM.CHANNELBASELINE  Quiet band energy of every channel, recorded BEFORE use, for dasim.detect(out, Baseline=base).
%
%   base = dasim.channelBaseline(quietOut)
%   base = dasim.channelBaseline({quiet1, quiet2, quiet3}, Band=[8 200])
%
%   quiet   one processed recording (dasim.process or dasim.importRecording output, fields dL, z, fs) or a cell array of them: recordings of the
%           same fibre, with the same channels and the same sampling rate, made while nothing was happening and EARLIER than (never overlapping)
%           the recording that is tested later.
%   base.E0 [m^2] per channel: mean square of the band-passed dL over each recording (the band-pass of dasim.detect); with several recordings the
%           MEDIAN over the recordings, so one recording with a transient does not decide. base.Floor: E0 is floored at 1 % of the median over the
%           channels when it is used [ASSUMED, as in detect's Normalize], so that a dead channel cannot divide by about 0.
%   Why: channels that are always loud (fading points, noisy connectors) win over weak events in the detector score. Normalize=true learns the
%   background from the same recording and hides an event that fills it; a baseline from an earlier quiet recording does not.
%   Rules and study: validation/BASELINE_RULES.md. Not tuned on any data; off by default in dasim.detect.
%
%   base.Band, base.fs, base.z, base.NumRecordings, base.Seconds (total length used)
%
%   Example
%     q = dasim.process(dasim.simulate(dasim.device("generic", FiberLength=100, PulseRate=1000), [], Duration=2, Seed=1));
%     base = dasim.channelBaseline(q);  hit = dasim.detect(q, Baseline=base);
%
%   LIMITS. The recordings must be quiet (check with dasim.checkQuiet) and must have the same channels, rate and positions as the recording that is scored; one quiet activity in the baseline raises that channel's quiet level for good.
%
%   See also dasim.detect, dasim.checkQuiet, dasim.noiseFromRecording.
arguments
    quiet
    opts.Band (1,2) double {mustBePositive} = [8 200]
    opts.EdgePad (1,1) logical = false      % use true for recorded data (they drift); default false keeps stored simulation numbers; mirror reflection of 1 s before the band-pass, as dasim.detect(EdgePad=true)
end
if isstruct(quiet), quiet = {quiet}; end
if ~iscell(quiet) || isempty(quiet)
    error('dasim:channelBaseline:badInput', 'Give one processed recording or a non-empty cell array of them.');
end
if opts.Band(1) >= opts.Band(2)
    error('dasim:channelBaseline:badBand', 'Band must be [low high] in Hz with low < high; got [%g %g]. Example: Band=[8 200].', opts.Band(1), opts.Band(2));
end
nr = numel(quiet);  E0 = [];  z0 = [];  fs0 = [];  secs = 0;
for i = 1:nr
    q = quiet{i};
    if ~(isstruct(q) && isscalar(q) && all(isfield(q, {'dL', 'z', 'fs'})))
        error('dasim:channelBaseline:badInput', 'Recording %d is not the output of dasim.process or dasim.importRecording.', i);
    end
    nCh = size(q.dL, 1);  nS = size(q.dL, 2);
    if i == 1
        z0 = q.z(:).';  fs0 = q.fs;
    else
        if nCh ~= numel(z0)
            error('dasim:channelBaseline:channelMismatch', 'Recording %d has %d channels, recording 1 has %d.', i, nCh, numel(z0));
        end
        if abs(q.fs - fs0) > 1e-6 * fs0
            error('dasim:channelBaseline:rateMismatch', 'Recording %d has sampling rate %.6g Hz, recording 1 has %.6g Hz.', i, q.fs, fs0);
        end
        if max(abs(q.z(:).' - z0)) > 0.01 * median(diff(z0))
            error('dasim:channelBaseline:channelMismatch', 'Recording %d has other channel positions than recording 1.', i);
        end
    end
    if q.fs < 2 * opts.Band(2)
        error('dasim:channelBaseline:rateTooLow', 'Sampling rate %.6g Hz is too low for the band up to %.6g Hz (needs at least twice that).', q.fs, opts.Band(2));
    end
    if nS < 0.5 * q.fs
        error('dasim:channelBaseline:tooShort', 'Recording %d is shorter than 0.5 s. Use recordings of at least a few seconds, or concatenate quiet pieces of the same channels.', i);
    end
    if ~all(isfinite(q.dL(:)))
        error('dasim:channelBaseline:notFinite', 'Recording %d contains NaN or Inf. Remove those samples (or the channels that have them) before building a baseline.', i);
    end
    Ei = zeros(nCh, 1);  blk = 500;
    for i0 = 1:blk:nCh
        ii = i0:min(i0 + blk - 1, nCh);
        Xf = dasim.internal.bandpassPadded(double(q.dL(ii, :)), q.fs, opts.Band, opts.EdgePad);
        Ei(ii) = mean(Xf.^2, 2);
    end
    E0 = [E0, Ei]; %#ok<AGROW>
    secs = secs + nS / q.fs;
end
base.E0 = median(E0, 2).';
base.Floor = 0.01;
base.Band = opts.Band;
base.fs = fs0;
base.z = z0;
base.NumRecordings = nr;
base.Seconds = secs;
end
