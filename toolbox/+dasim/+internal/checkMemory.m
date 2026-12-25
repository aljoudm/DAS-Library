function gb = checkMemory(dev, duration)
%CHECKMEMORY  Estimate the peak memory of a simulation and stop with an error above the limit.
%   gb = dasim.internal.checkMemory(dev, duration)
%   Stored waterfall = NumChannels * Pulses * 8 bytes (complex single, as in params.m mem_GB);
%   peak estimate = dev.MemoryFactor * waterfall. Limit = dev.MemoryLimitGB.
Np = dasim.internal.numPulses(dev, duration);
waterfall = dev.NumChannels * Np * 8 / 1e9;
gb = dev.MemoryFactor * waterfall;
if gb > dev.MemoryLimitGB
    error('dasim:device:memory', ...
        ['Estimated peak memory %.2f GB (waterfall %.2f GB) exceeds the limit of %.2f GB: %d channels x %d pulses. ' ...
         'Shorten Duration, lower PulseRate or FiberLength.'], gb, waterfall, dev.MemoryLimitGB, dev.NumChannels, Np);
end
end
