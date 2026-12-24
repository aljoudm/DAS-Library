function [X, t] = brnoSlab(h5, chans, row0, row1, spr, nt, dec)
%BRNOSLAB  Raw counts of some channels and rows, low-passed (FFT, 0.4*fs/dec = 200 Hz for 20 kHz/40) and decimated.
%   [X, t] = brnoSlab(h5, chans, row0, row1, spr, nt, dec)
%   chans: 1-based channel numbers (contiguous); rows 0-based as in the labels. X is single [channel x time] at fs/dec,
%   t [s] from the start of row0. int16 counts have unknown units; the mean is removed, wraps of the int16 are undone.
chans = double(chans);  row0 = double(row0);  row1 = double(row1);  spr = double(spr);  nt = double(nt);
s0 = row0 * spr + 1;
n  = min((row1 - row0 + 1) * spr, nt - s0 + 1);
n  = floor(n / dec) * dec;
nc = numel(chans);
X = zeros(nc, n / dec, 'single');
blk = 32;
for a = 1:blk:nc
    b = min(nc, a + blk - 1);
    raw = double(h5read(h5, '/Acquisition/Raw[0]/RawData', [chans(a) s0], [b - a + 1, n]));
    wraps = round(diff(raw, 1, 2) / 65536);
    raw = raw - 65536 * [zeros(size(raw, 1), 1), cumsum(wraps, 2)];
    raw = raw - mean(raw, 2);
    X(a:b, :) = single(dasim.internal.decimateFft(raw, 20000, dec, 2));
end
t = (0:size(X, 2) - 1) / (20000 / dec);
end
