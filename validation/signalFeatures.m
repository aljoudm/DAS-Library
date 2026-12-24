function F = signalFeatures(x, fs, wantBursts, band)
%SIGNALFEATURES  Scale-free features of one channel signal (no absolute amplitude is used).
%   F = signalFeatures(x, fs, wantBursts)    x: row vector at fs (500 Hz), any unit.
%   Band 8-200 Hz (FFT), envelope = sqrt(movmean(x^2, 30 ms)).
%   Spectrum (Welch, 1 s Hann segments, 50 % overlap; shorter segments if x is short), normalised to sum 1 on 8:2:200 Hz:
%     F.fg, F.psd, F.bandFrac (8-20, 20-40, 40-80, 80-200 Hz), F.centroid [Hz], F.peakHz [Hz] (PSD smoothed over 9 Hz), F.slope (log-log, 10-100 Hz)
%   Bursts (wantBursts): envelope peaks above max(median + 4 robust sigma, 10 % of the largest envelope value), at least 0.25 s apart:
%     F.nBursts, F.interval [s] (median of the gaps), F.intervalIQR, F.tau [s] (time for the envelope to fall to 1/e of a peak),
%     F.burstFWHM [s]. NaN when fewer than 4 bursts.
%   F.passage [s]: full width at half maximum of the 0.1 s-smoothed energy over the whole x.
if nargin < 4, band = [8 200]; end              % band [2 200] is used only by checkLowBand
x = double(x(:)).';
x = x - mean(x);
xb = dasim.internal.bandpass(x, fs, band, 2);
n = numel(xb);
env = sqrt(movmean(xb.^2, max(3, round(0.03*fs))));

seg = round(fs);
if n < 4*seg, seg = max(64, floor(n/3)); end
hop = floor(seg/2);  w = 0.5 - 0.5*cos(2*pi*(0:seg-1)/seg);
starts = 1:hop:(n - seg + 1);
P = zeros(1, seg);
for s = starts
    P = P + abs(fft(xb(s:s+seg-1) .* w)).^2;
end
fr = (0:seg-1) * fs / seg;
half = 1:floor(seg/2);
F.fg = ceil(band(1)/2)*2:2:200;
p = interp1(fr(half), P(half), F.fg, 'linear');
F.psdAbs = p / numel(starts);                  % absolute (counts^2 per bin), comparable between windows of the same channel
F.psd = p / sum(p);
edges = [8 20 40 80 200.001];          % band fractions are meaningful for band(1) = 8 only
F.bandFrac = zeros(1, 4);
for b = 1:4
    F.bandFrac(b) = sum(F.psd(F.fg >= edges(b) & F.fg < edges(b+1)));
end
F.centroid = sum(F.fg .* F.psd);
ps = movmean(F.psd, 5);
[~, k] = max(ps);  F.peakHz = F.fg(k);
m = F.fg >= max(10, band(1)) & F.fg <= 100;
c = polyfit(log10(F.fg(m)), log10(F.psd(m)), 1);
F.slope = c(1);

e2 = movmean(env.^2, max(3, round(0.10*fs)));
[mx, k] = max(e2);
lo = k;  while lo > 1 && e2(lo-1) >= mx/2, lo = lo - 1; end
hi = k;  while hi < n && e2(hi+1) >= mx/2, hi = hi + 1; end
F.passage = (hi - lo + 1) / fs;

F.nBursts = 0;  F.interval = NaN;  F.intervalIQR = NaN;  F.tau = NaN;  F.burstFWHM = NaN;  F.burstTimes = [];
if wantBursts
    med = median(env);  sig = 1.4826 * median(abs(env - med));
    thr = max(med + 4*sig, 0.10*max(env));
    cand = find(env(2:end-1) >= env(1:end-2) & env(2:end-1) > env(3:end) & env(2:end-1) > thr) + 1;
    [~, ord] = sort(env(cand), 'descend');  cand = cand(ord);
    keep = [];
    for i = cand(:).'
        if isempty(keep) || all(abs(keep - i) >= 0.25*fs), keep(end+1) = i; end %#ok<AGROW>
    end
    keep = sort(keep);
    F.nBursts = numel(keep);  F.burstTimes = (keep - 1) / fs;
    if numel(keep) >= 4
        g = diff(keep) / fs;
        F.interval = median(g);
        sg = sort(g);  q = @(pp) interp1(1:numel(sg), sg, 1 + (numel(sg)-1)*pp);
        F.intervalIQR = q(0.75) - q(0.25);
        tau = [];  fw = [];
        for i = keep
            seg2 = env(i : min(n, i + round(0.5*fs)));
            j = find(seg2 < seg2(1)/exp(1), 1);
            if ~isempty(j), tau(end+1) = (j - 1) / fs; end %#ok<AGROW>
            a = i;  while a > 1 && env(a-1) >= env(i)/2, a = a - 1; end
            b = i;  while b < n && env(b+1) >= env(i)/2, b = b + 1; end
            fw(end+1) = (b - a + 1) / fs; %#ok<AGROW>
        end
        if ~isempty(tau), F.tau = median(tau); end
        F.burstFWHM = median(fw);
    end
end
end
