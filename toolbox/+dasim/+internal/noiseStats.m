function [rmsBand, f, psd] = noiseStats(X, fs, band, pad)
%DASIM.INTERNAL.NOISESTATS  Per-channel rms in a band and per-channel power spectrum of X [channels x time], base MATLAB.
%   rmsBand [channels x 1]: rms of the band-passed signal.   f [Hz] and psd [channels x numel(f)]: |FFT|^2 / (n*fs) (one-sided, mean removed).
if nargin < 4, pad = false; end
X = double(X);
X = X - mean(X, 2);
n = size(X, 2);
if pad       % mirror reflection of 1 s at both ends: no periodic jump (dasim.internal.bandpassPadded); the spectrum is taken from the extended record
    np = min(n - 1, round(fs));
    rmsBand = sqrt(mean(dasim.internal.bandpassPadded(X, fs, band, true).^2, 2));
    X = [X(:, np + 1:-1:2), X, X(:, end - 1:-1:end - np)];  n = size(X, 2);
else
    rmsBand = sqrt(mean(dasim.internal.bandpass(X, fs, band, 2).^2, 2));
end
F = fft(X, [], 2);
k = 1:floor(n/2) + 1;
f = (k - 1) * fs / n;
psd = abs(F(:, k)).^2 / (n * fs);
end
