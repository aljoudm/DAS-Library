function [F, S] = realEventFeatures(ev, wantBursts, band)
%REALEVENTFEATURES  Features of one annotated Brno event at the channel where it is strongest.
%   [F, S] = realEventFeatures(ev, wantBursts)    ev: one row of brnoEvents.
%   Reads the event's rows (+-5 rows = +-0.5 s) and channels (+-10), 20 kHz -> 500 Hz. The curve gives the channel of the source for every
%   row; for every candidate channel the PASSAGE is the longest run of rows where the curve is within 8 channels of it (at least 0.3 s).
%   The event channel c* is the candidate with the largest passage energy relative to its own median energy (this uses
%   the energy only, never the spectrum or the intervals). Spectrum, bursts: over the passage at c*. Passage duration: over the whole
%   window at c*. Spatial width: across channels at the time of maximum energy.
%   S: the slab for figures (Xb band-passed [channel x time], t, chans, cstar index, run indices).
if nargin < 3, band = [8 200]; end
fs = 500;  dec = 40;
R = floor(ev.nt / ev.spr);
row0 = max(0, ev.ymin - 5);  row1 = min(R - 1, ev.ymax + 5);
chans = max(1, ev.xmin - 10) : min(ev.nch, ev.xmax + 10);
[X, t] = brnoSlab(ev.h5, chans, row0, row1, ev.spr, ev.nt, dec);
Xb = dasim.internal.bandpass(double(X), fs, [8 200], 2);
E2 = movmean(Xb.^2, 15, 2);
n = size(Xb, 2);
rowOf = row0 + floor(((0:n-1) * dec) / ev.spr);
tr = ev.traj{1};
ci = reshape(tr(min(max(rowOf - ev.ymin + 1, 1), numel(tr))), 1, []);
insideRows = rowOf >= ev.ymin & rowOf <= ev.ymax;
best = -inf;  bk = 0;  brun = [];
cand = find(chans >= ev.xmin & chans <= ev.xmax);
for k = cand(:).'
    m = insideRows & abs(ci - chans(k)) <= 8;
    d = diff([0 m 0]);  a = find(d == 1);  b = find(d == -1) - 1;
    if isempty(a), continue, end
    [len, q] = max(b - a + 1);
    if len < 0.3*fs, continue, end
    run = a(q):b(q);
    sc = mean(E2(k, run)) / median(E2(k, :));
    if sc > best, best = sc; bk = k; brun = run; end
end
if bk == 0
    error('realEventFeatures:noPassage', 'No channel with a passage of 0.3 s for %s curve %d.', ev.recording, ev.curve);
end
if band(1) == 8
    F = signalFeatures(Xb(bk, brun), fs, wantBursts);
else
    F = signalFeatures(double(X(bk, brun)), fs, wantBursts, band);      % the same passage, with another lower limit (report only)
end
Fw = signalFeatures(Xb(bk, :), fs, false);
F.passage = Fw.passage;
F.width = spatialWidth(Xb, fs, bk, ev.spacing);
F.cstar = chans(bk);  F.passageLen = numel(brun) / fs;  F.score = best;  F.nChan = numel(cand);
S.Xb = Xb;  S.t = t;  S.chans = chans;  S.k = bk;  S.run = brun;  S.fs = fs;  S.spacing = ev.spacing;
end
