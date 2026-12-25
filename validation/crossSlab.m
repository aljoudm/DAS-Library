function X = crossSlab(h5, chans, s0, n, nt, dec)
%CROSSSLAB  Like brnoSlab but for an arbitrary raw sample range, with the missing part at the start or the end of the recording made by mirror reflection.
%   X = crossSlab(h5, chans, s0, n, nt, dec)   s0 = first raw sample (1-based, may be < 1), n = number of raw samples (multiple of dec), nt = samples in the file.
%   Counts are low-passed (FFT) and decimated by dec as in brnoSlab. Samples before 1 or after nt do not exist: the decimated signal is extended by mirror
%   reflection there (documented alternative at the start and the end of a recording; the first and last 2 s of a recording are therefore less reliable).
chans = double(chans);  nc = numel(chans);
a = max(1, s0);  b = min(nt, s0 + n - 1);
a = a + mod(s0 - a, dec);                            % keep the decimation grid of s0
nread = floor((b - a + 1) / dec) * dec;
nd = n / dec;  X = zeros(nc, nd, 'single');
iLeft = (a - s0) / dec;                              % decimated samples missing on the left
nmid = nread / dec;
blk = 32;
for i0 = 1:blk:nc
    j1 = min(nc, i0 + blk - 1);
    raw = double(h5read(h5, '/Acquisition/Raw[0]/RawData', [chans(i0) a], [j1 - i0 + 1, nread]));
    wraps = round(diff(raw, 1, 2) / 65536);
    raw = raw - 65536 * [zeros(size(raw, 1), 1), cumsum(wraps, 2)];
    raw = raw - mean(raw, 2);
    X(i0:j1, iLeft + (1:nmid)) = single(dasim.internal.decimateFft(raw, 20000, dec, 2));
end
if iLeft > 0
    X(:, 1:iLeft) = X(:, iLeft + 1 + (iLeft:-1:1));
end
iRight = nd - iLeft - nmid;
if iRight > 0
    last = iLeft + nmid;
    X(:, last + 1:nd) = X(:, last - (1:iRight));
end
end
