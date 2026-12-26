function tests = test_anydevice
%TEST_ANYDEVICE  Found by the any-device study (validation/ANY_DEVICE_RESULTS.md): a wrong number without any message now gives a warning or an error. Each test failed before the correction.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
tc.TestData.dev = dasim.device("generic", FiberLength=300, PulseRate=1000, GaugeLength=20, Resolution=10, ChannelSpacing=2);
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

% ---------------------------------------------------------------- phase beyond +-pi
function testElongationBeyondTheLimitWarns(tc)
dev = tc.TestData.dev;  lim = pi / dev.StrainPhaseFactor;
big = dasim.event("sine", Position=150, Width=20, Amplitude=3 * lim);
tc.verifyWarning(@() dasim.simulate(dev, big, Duration=0.2, Seed=1), 'dasim:simulate:phaseBeyondLimit');
small = dasim.event("sine", Position=150, Width=20, Amplitude=0.5 * lim);
tc.verifyWarningFree(@() dasim.simulate(dev, small, Duration=0.2, Seed=1));
% a wide event spreads the elongation over more than the gauge: the gauge sees only G/W of it, so 3 x the limit over 3 gauges is allowed
wide = dasim.event("sine", Position=150, Width=60, Amplitude=0.9 * lim * 3);
tc.verifyWarningFree(@() dasim.simulate(dev, wide, Duration=0.2, Seed=1));
end

function testTheWarningIsRight(tc)
% above the limit the recovered value really is wrong (the reason for the warning)
dev = tc.TestData.dev;  lim = pi / dev.StrainPhaseFactor;
ev = dasim.event("sine", Position=150, Width=20, Amplitude=3 * lim, Frequency=100);
w = warning('off', 'dasim:simulate:phaseBeyondLimit');  c = onCleanup(@() warning(w));
o = dasim.process(dasim.simulate(dev, ev, Duration=0.5, Seed=1, Noise=false));
tc.verifyLessThan(max(abs(o.dL(:))), 1.0001 * lim);
end

% ---------------------------------------------------------------- vibration above half the pulse rate
function testAliasedVibrationWarns(tc)
dev = tc.TestData.dev;                                   % pulse rate 1000 Hz
tc.verifyWarning(@() dasim.simulate(dev, dasim.event("sine", Position=150, Frequency=700), Duration=0.2, Seed=1), 'dasim:simulate:aboveNyquist');
tc.verifyWarningFree(@() dasim.simulate(dev, dasim.event("sine", Position=150, Frequency=300), Duration=0.2, Seed=1));
slow = dasim.device("generic", FiberLength=300, PulseRate=150, GaugeLength=20, Resolution=10, ChannelSpacing=2);
tc.verifyWarning(@() dasim.simulate(slow, dasim.event("digging", Position=150), Duration=1, Seed=1), 'dasim:simulate:aboveNyquist');
end

% ---------------------------------------------------------------- too few scatterers in a resolution cell
function testShortPulseWarns(tc)
tc.verifyWarning(@() dasim.device("generic", FiberLength=300, PulseRate=1000, Resolution=1, ChannelSpacing=1, GaugeLength=4), 'dasim:device:fewScatterers');
tc.verifyWarningFree(@() dasim.device("generic", FiberLength=300, PulseRate=1000, Resolution=10, ChannelSpacing=2, GaugeLength=20));
end

% ---------------------------------------------------------------- impossible or implausible device values
function testImpossibleDeviceValuesStop(tc)
tc.verifyError(@() dasim.device("generic", Wavelength=1550, FiberLength=300, PulseRate=1000), 'dasim:device:badValue');          % nm given as m
tc.verifyError(@() dasim.device("generic", Wavelength=1.55e-3, FiberLength=300, PulseRate=1000), 'dasim:device:badValue');
tc.verifyError(@() dasim.device("generic", GroupIndex=0.5, FiberLength=300, PulseRate=1000), 'dasim:device:badValue');             % faster than light
tc.verifyError(@() dasim.device("generic", GroupIndex=1468, FiberLength=300, PulseRate=100), 'dasim:device:badValue');
end

function testImplausibleDeviceValuesWarn(tc)
tc.verifyWarning(@() dasim.device("generic", Attenuation=200, FiberLength=300, PulseRate=1000), 'dasim:device:implausible');
tc.verifyWarning(@() dasim.device("generic", PeakPower=100, FiberLength=300, PulseRate=1000), 'dasim:device:implausible');
tc.verifyWarning(@() dasim.device("generic", ChannelSpacing=0.002, Resolution=10, FiberLength=300, PulseRate=1000), 'dasim:device:implausible');
tc.verifyWarningFree(@() dasim.device("generic", Attenuation=0.35, PeakPower=1, FiberLength=300, PulseRate=1000));
end

% ---------------------------------------------------------------- messages that say what to do
function testInputMessagesNameTheFix(tc)
dev = tc.TestData.dev;
tc.verifyError(@() dasim.simulate(5, [], Duration=0.2), 'dasim:simulate:badDevice');
tc.verifyError(@() dasim.plotWaterfall(5), 'dasim:plotWaterfall:badInput');
tc.verifyError(@() dasim.comparePath([], []), 'dasim:comparePath:badInput');
tc.verifyError(@() dasim.detect(dasim.process(dasim.simulate(dev, [], Duration=0.2, Seed=1)), Band="wide"), 'dasim:detect:badBand');
try
    dasim.simulate(dev, dasim.event("walking", Position=-20), Duration=0.2);
    tc.verifyFail('no error');
catch e
    tc.verifySubstring(e.message, 'Give a Position');
end
try
    dasim.device("generic", FiberLength=0.5, PulseRate=1000);
    tc.verifyFail('no error');
catch e
    tc.verifySubstring(e.message, 'Lengthen the fibre');
end
end
