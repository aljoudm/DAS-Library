function D = studyDevices()
%STUDYDEVICES  The simulated devices of the validation. A: generic (10 m resolution, 2 m spacing, 20 m gauge). B: 2 m resolution, 1 m spacing,
%   10 m gauge [ASSUMED], 2.5 W so that its SNR equals that of A (34.8 dB). B4: as B with a 4 m gauge (sensitivity: the real gauge length is unknown).
%   All: 150 m of fibre, 2000 Hz pulse rate.
D.A  = dasim.device("generic", FiberLength=150, PulseRate=2000);
D.B  = dasim.device("generic", FiberLength=150, PulseRate=2000, Resolution=2, ChannelSpacing=1, GaugeLength=10, PeakPower=2.5);
D.B4 = dasim.device("generic", FiberLength=150, PulseRate=2000, Resolution=2, ChannelSpacing=1, GaugeLength=4, PeakPower=2.5);
end
