function id = adExpectStop(s)
%ADEXPECTSTOP  The stop that validation/ANY_DEVICE_RULES.md predicts for a setting from its numbers alone ("" = none), in the order of dasim.device.
c = 299792458;
dz = s.ChannelSpacing;  R = s.Resolution;  G = s.GaugeLength;  L = s.FiberLength;  n = s.GroupIndex;
id = "";
if R < dz * (1 - 1e-9), id = "dasim:device:pulseShorterThanSample"; return, end
if s.PulseRate >= c / (2 * n * L), id = "dasim:device:pulseRateTooHigh"; return, end
Gs = round(G / dz);  Nw = round(R / dz);  Nz = floor(L / dz);
if Gs < 1, id = "dasim:device:gaugeTooShort"; return, end
if Nz <= Gs + Nw, id = "dasim:device:fiberTooShort"; return, end
end
