function y = decimateFft(x, fs, dec, dim)
%DECIMATEFFT  Low-pass (FFT, base MATLAB) and keep every dec-th sample along one dimension.
%   y = dasim.internal.decimateFft(x, fs, dec, dim)   fs = sampling rate of x [Hz]
%
%   Replaces decimate_cols of full-das das_window.m (butter 4th order, cut-off 0.8/dec of Nyquist,
%   filtfilt). Here the cut-off is the same, 0.4 * fs/dec Hz, but a brick-wall FFT filter on the whole
%   record: no toolbox, zero phase. Because the record is treated as periodic, the first and last
%   samples show a small edge ripple; it is not removed.
if nargin < 4, dim = 1; end
if dec == 1
    y = x;
    return
end
fsOut = fs / dec;
y = dasim.internal.bandpass(x, fs, [0, 0.4*fsOut], dim);
idx = repmat({':'}, 1, ndims(x));
idx{dim} = 1:dec:size(x, dim);
y = y(idx{:});
end
