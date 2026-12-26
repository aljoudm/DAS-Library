function d = adMakeDev(s, powerScale, resScale)
%ADMAKEDEV  Device of one setting s (a table row or struct). powerScale, resScale (default 1) multiply PeakPower and Resolution.
if nargin < 2, powerScale = 1; end
if nargin < 3, resScale = 1; end
args = {"generic", "Wavelength", s.Wavelength, "FiberLength", s.FiberLength, "Attenuation", s.Attenuation, "GroupIndex", s.GroupIndex, ...
        "PeakPower", s.PeakPower * powerScale, "Resolution", s.Resolution * resScale, "ChannelSpacing", s.ChannelSpacing, ...
        "PulseRate", s.PulseRate, "GaugeLength", s.GaugeLength};
if ~isnan(s.SNR), args = [args {"SNR", s.SNR}]; end
d = dasim.device(args{:});
end
