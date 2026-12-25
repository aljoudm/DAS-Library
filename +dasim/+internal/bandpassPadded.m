function y = bandpassPadded(x, fs, band, pad)
%BANDPASSPADDED  Band-pass along dimension 2 after an even (mirror) reflection at both ends (no periodic jump), base MATLAB only.
%   y = dasim.internal.bandpassPadded(x, fs, [f1 f2], pad)   pad = true: extend every row by 1 s (at most size(x,2)-1 samples) by even (mirror) reflection
%   (x(1+k), x(end-k)); value continuous at both ends, band-pass (dasim.internal.bandpass), cut back to the original length. pad = false: plain bandpass.
%   Why: the FFT band-pass treats a record as periodic. A drift between the first and the last sample is a jump, which leaks energy into
%   every band and appears in the first and last samples (validation/EDGE_RESULTS.md). The mirror reflection removes the jump (an odd reflection would double the noise near the ends: tested, 48 % first or last block on white noise).
if ~pad
    y = dasim.internal.bandpass(x, fs, band, 2);
    return
end
n = size(x, 2);  np = min(n - 1, round(fs));
left = x(:, np + 1:-1:2);
right = x(:, end - 1:-1:end - np);
y = dasim.internal.bandpass([left, x, right], fs, band, 2);
y = y(:, np + 1:np + n);
end
