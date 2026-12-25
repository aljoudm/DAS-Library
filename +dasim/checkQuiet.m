function res = checkQuiet(recordings, opts)
%DASIM.CHECKQUIET  Warns when recordings you call "quiet" are not quiet: loud channels, activity that repeats elsewhere on the cable, and edge effects.
%
%   res = dasim.checkQuiet(recordings)
%   res = dasim.checkQuiet(recordings, MirrorSum=1632, Warn=false)
%
%   Use it before you make a threshold, a baseline (dasim.channelBaseline) or a noise model (dasim.noiseFromRecording) from recordings that you believe are quiet.
%
%   Inputs
%     recordings   one recording or a cell array of recordings (output of dasim.process or dasim.importRecording)
%     Band         ([8 min(200, 0.4*fs)] Hz) band of the energy
%     MirrorSum    ([]) channel sum s of a cable that returns along its own route (an event at channel c is seen again at s - c). Empty: searched in the data.
%     Warn         (true) issue a MATLAB warning for every problem found (identifiers dasim:checkQuiet:loudChannels, :loudRecording, :repeatingActivity, :edgeEffect)
%   Outputs (struct res)
%     LoudChannels     share of channels whose band energy is more than 6 robust sigmas (1.4826 MAD of the log energy) above the median, per recording
%     LoudRecording    level of each recording (median channel energy) divided by the median of the recordings; > 3 is called loud (needs >= 3 recordings)
%     Repeat           struct: Sum (channel sum with the strongest correlation between channel c and channel Sum - c, or NaN), Correlation (mean, over c, of the correlation of the
%                      log energy in 0.1 s bins), Strength (robust sigmas above the other sums), ActiveShare (share of channels that are correlated with their partner)
%     EdgeEffect       median over channels of the energy of the first and of the last 0.5 s block divided by the median block, per recording; > 1.1 is called an edge effect
%     Problems         string array of what was found (empty: nothing found)
%   LIMITS. These checks find loud and repeated activity, not every kind of unwanted signal; a recording with only constant noise is passed. The repeat check needs
%   at least 2 s of data and 100 channels. A short quiet recording can have a loud second by chance. "Nothing found" is not proof that the recordings are quiet.
%
%   Example
%     rec = dasim.process(dasim.simulate(dasim.device("generic", FiberLength=300, PulseRate=1000, GaugeLength=10, Resolution=10, ChannelSpacing=2, PeakPower=0.1), [], Duration=4, Seed=1));
%     res = dasim.checkQuiet(rec);  disp(res.Problems)
%
%   See also dasim.evaluate, dasim.channelBaseline, dasim.noiseFromRecording, dasim.detect (EdgePad).

arguments
    recordings
    opts.Band (1,2) double = [NaN NaN]
    opts.MirrorSum double = []
    opts.Warn (1,1) logical = true
end
if isstruct(recordings), recordings = {recordings}; end
if ~iscell(recordings) || isempty(recordings)
    error('dasim:checkQuiet:badInput', 'Give one recording or a cell array of recordings (output of dasim.process or dasim.importRecording).');
end
nR = numel(recordings);  loud = zeros(nR, 1);  lev = zeros(nR, 1);  edge = zeros(nR, 2);
rep = struct('Sum', NaN, 'Correlation', NaN, 'Strength', NaN, 'ActiveShare', NaN);  repAll = repmat(rep, nR, 1);
for i = 1:nR
    o = recordings{i};
    if ~(isstruct(o) && all(isfield(o, {'dL', 'z', 'fs'})))
        error('dasim:checkQuiet:badInput', 'Recording %d is not a recording. Use the output of dasim.process or dasim.importRecording (a struct with dL, z and fs).', i);
    end
    fs = o.fs;  band = opts.Band;  if any(isnan(band)), band = [8 min(200, 0.4 * fs)]; end
    if band(2) > fs / 2, error('dasim:checkQuiet:badBand', 'Band %g-%g Hz is above the Nyquist frequency %g Hz of recording %d. Give Band=[low high] with high <= %g.', band(1), band(2), fs / 2, i, fs / 2); end
    X = double(o.dL);  nCh = size(X, 1);  nT = size(X, 2);
    Xf = dasim.internal.bandpass(X, fs, band, 2);  E = mean(Xf.^2, 2);
    le = log(E + eps);  m = median(le);  s = 1.4826 * median(abs(le - m));  loud(i) = mean(le > m + 6 * max(s, 1e-3));  lev(i) = median(E);
    nb = round(0.5 * fs);  nK = floor(nT / nb);
    if nK >= 4
        Eb = squeeze(mean(reshape(Xf(:, 1:nb*nK).^2, nCh, nb, nK), 2));  Eb = Eb ./ median(Eb, 2);
        edge(i, :) = [median(Eb(:, 1)) median(Eb(:, end))];
    end
    nBin = floor(nT / round(0.1 * fs));
    if nBin >= 20 && nCh >= 100
        repAll(i) = repeatCheck(Xf, fs, opts.MirrorSum);
    end
end
res.LoudChannels = loud;  res.LoudRecording = lev / median(lev);  res.EdgeEffect = edge;  res.Repeat = repAll;  prob = strings(0, 1);
for i = 1:nR
    if loud(i) > 0.05
        prob(end+1, 1) = sprintf('Recording %d: %.0f %% of the channels are much louder than the rest (loud channels). Remove them or use a recording without that activity.', i, 100 * loud(i)); %#ok<AGROW>
        if opts.Warn, warning('dasim:checkQuiet:loudChannels', '%s', prob(end)); end
    end
    if nR >= 3 && res.LoudRecording(i) > 3
        prob(end+1, 1) = sprintf('Recording %d is %.1f times louder than the median recording. It is probably not quiet.', i, res.LoudRecording(i)); %#ok<AGROW>
        if opts.Warn, warning('dasim:checkQuiet:loudRecording', '%s', prob(end)); end
    end
    r = repAll(i);
    if isfinite(r.Strength) && r.Strength > 3 && r.Correlation > 0.1 && r.ActiveShare > 0.05
        prob(end+1, 1) = sprintf('Recording %d: activity repeats at channel sum %d (%.0f %% of the channels are correlated with channel %d - c). On a cable that returns along its route an event is seen twice; a "quiet" recording with activity has it at both places. Check both.', i, r.Sum, 100 * r.ActiveShare, r.Sum); %#ok<AGROW>
        if opts.Warn, warning('dasim:checkQuiet:repeatingActivity', '%s', prob(end)); end
    end
    if any(edge(i, :) > 1.1)
        prob(end+1, 1) = sprintf('Recording %d: the first/last 0.5 s carry %.2f/%.2f times the usual energy (edge effect of the periodic band-pass). Use EdgePad=true in dasim.detect, dasim.channelBaseline and dasim.noiseFromRecording, or read 2 s more on both sides.', i, edge(i, 1), edge(i, 2)); %#ok<AGROW>
        if opts.Warn, warning('dasim:checkQuiet:edgeEffect', '%s', prob(end)); end
    end
end
res.Problems = prob;
end

function r = repeatCheck(Xf, fs, mirrorSum)
nCh = size(Xf, 1);  nb = round(0.1 * fs);  nBin = floor(size(Xf, 2) / nb);
A = log10(squeeze(mean(reshape(Xf(:, 1:nb*nBin).^2, nCh, nb, nBin), 2)) + eps);
A = A - mean(A, 2);  A = A ./ (sqrt(sum(A.^2, 2)) + eps);
G = A * A.';                                          % correlation of every pair
sums = 3:(2 * nCh - 1);  M = nan(size(sums));
for k = 1:numel(sums)
    s = sums(k);  c = max(1, s - nCh):floor((s - 100) / 2);  if numel(c) < 20, continue, end
    M(k) = mean(G(sub2ind([nCh nCh], c, s - c)));
end
if ~isempty(mirrorSum), [~, k0] = min(abs(sums - mirrorSum)); k = k0; else, [~, k] = max(M); end
med = median(M, 'omitnan');  sg = 1.4826 * median(abs(M - med), 'omitnan');
r.Sum = sums(k);  r.Correlation = M(k);  r.Strength = (M(k) - med) / max(sg, 1e-6);
c = max(1, r.Sum - nCh):floor((r.Sum - 100) / 2);  rr = G(sub2ind([nCh nCh], c, r.Sum - c));
r.ActiveShare = mean(rr > 0.4);
end
