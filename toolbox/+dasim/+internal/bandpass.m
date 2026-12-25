function y = bandpass(x, fs, band, dim)
%BANDPASS  Ideal (FFT) band-pass along one dimension, base MATLAB only.
%   y = dasim.internal.bandpass(x, fs, [f1 f2])        along dimension 1
%   y = dasim.internal.bandpass(x, fs, [f1 f2], dim)
%
%   Keeps the FFT bins with f1 <= |f| <= f2 and removes the rest (zero phase, no ringing control:
%   it is a brick-wall filter on the whole record). Replaces butter/filtfilt of the original code.
%   Error if f2 is above the Nyquist frequency fs/2: the band cannot be represented then.
if nargin < 4, dim = 1; end
if band(2) > fs/2
    error('dasim:internal:pulseRateTooLow', ...
        'Band %.4g-%.4g Hz needs a pulse rate of at least %.4g Hz (Nyquist); got %.4g Hz.', ...
        band(1), band(2), 2*band(2), fs);
end
n = size(x, dim);
f = (0:n-1) * fs / n;
f = min(f, fs - f);                         % fold to |f|
keep = f >= band(1) & f <= band(2);
sz = ones(1, ndims(x));  sz(dim) = n;
keep = reshape(keep, sz);
y = real(ifft(fft(x, [], dim) .* keep, [], dim));
end
