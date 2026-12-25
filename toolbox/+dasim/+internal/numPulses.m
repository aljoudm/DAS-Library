function N = numPulses(dev, duration)
%NUMPULSES  Number of pulses in a recording of the given duration [s].
%   Even number, as in das_params.m: 2*round(T*PRF/2) (even for the FFT bins).
N = 2 * round(duration * dev.PulseRate / 2);
if N < 2
    error('dasim:device:durationTooShort', 'Duration %.4g s holds fewer than 2 pulses at %.6g Hz.', duration, dev.PulseRate);
end
end
