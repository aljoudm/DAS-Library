function [rmsBand, f, psd] = noiseStats(X, fs, band)
%DASIM.INTERNAL.NOISESTATS  Per-channel rms in a band and per-channel power spectrum of X [channels x time], base MATLAB.
%   rmsBand [channels x 1]: rms of the band-passed signal.   f [Hz] and psd [channels x numel(f)]: |FFT|^2 / (n*fs) (one-sided, mean removed).
X = double(X);
X = X - mean(X, 2);
n = size(X, 2);
rmsBand = sqrt(mean(dasim.internal.bandpass(X, fs, band, 2).^2, 2));
F = fft(X, [], 2);
k = 1:floor(n/2) + 1;
f = (k - 1) * fs / n;
psd = abs(F(:, k)).^2 / (n * fs);
end
