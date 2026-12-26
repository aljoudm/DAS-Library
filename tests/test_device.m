function tests = test_device
%TEST_DEVICE  Step 1 checks: derived values follow every input field; every invalid case gives a clear error.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox');
tc.TestData.root = root;
tc.TestData.oldPath = addpath(root);
tc.TestData.c = 299792458;
% a changed Wavelength warns by design (tested in testWavelengthWarning); keep the other tests quiet
tc.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture('dasim:device:wavelengthNotUpdated'));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

%% ---------------------------------------------------------------- reference
function testMatchesOriginalEngineParameters(tc)
% Same parameters as the original engine run saved in tests/reference.
a = load(fullfile(fileparts(tc.TestData.root), 'tests', 'reference', 'ref_original_L2000_seed42.mat'));
P = a.ref.P;
dev = dasim.device("generic", FiberLength=2000, PulseRate=2000);
pairs = {'PulseWidth','tau'; 'SamplingRate','fs'; 'ChannelSpacing','dz_adc'; 'Resolution','dz_res'; ...
         'GaugeSamples','G'; 'WindowSamples','Nw'; 'NumChannels','Nz'; 'StrainPhaseFactor','k_strain'; ...
         'Beta','beta'; 'AlphaPower','alpha'; 'CaptureFactor','S'; 'BackscatterPower0','P_bs0'; ...
         'NoisePower','P_noise'; 'SNR','SNR_dB'; 'RoundTripTime','T_rt'; 'PulseRateMax','PRF_max'; ...
         'MaxVibrationFrequency','f_vib_max'; 'FineSpacing','dz_fine'};
for i = 1:size(pairs, 1)
    verifyEqual(tc, dev.(pairs{i,1}), P.(pairs{i,2}), 'RelTol', 1e-12, ...
        sprintf('%s differs from original %s', pairs{i,1}, pairs{i,2}));
end
end

function testWavelengthWarning(tc)
% GroupIndex and BackscatterCoefficient hold at 1550 nm only: changing Wavelength must warn
warning('on', 'dasim:device:wavelengthNotUpdated');
verifyWarning(tc, @() dasim.device('generic', FiberLength=2000, PulseRate=2000, Wavelength=1310e-9), 'dasim:device:wavelengthNotUpdated');
verifyWarningFree(tc, @() dasim.device('generic', FiberLength=2000, PulseRate=2000));
verifyWarningFree(tc, @() dasim.device('generic', FiberLength=2000, PulseRate=2000, Wavelength=1550e-9));
end

%% ---------------------------------------------------------------- one field at a time
function testEachFieldUpdatesDerivedValues(tc)
c = tc.TestData.c;
base = dasim.device("generic", FiberLength=2000, PulseRate=2000);
n = base.GroupIndex;  xi = base.StrainOpticFactor;  P0 = base.PeakPower;

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, Wavelength=1310e-9);
verifyEqual(tc, d.StrainPhaseFactor, 4*pi*n*xi/1310e-9, 'RelTol', 1e-12);
verifyEqual(tc, d.Beta, 2*pi*n/1310e-9, 'RelTol', 1e-12);
verifyEqual(tc, d.PulseWidth, base.PulseWidth);                      % unchanged

d = dasim.device("generic", FiberLength=4000, PulseRate=2000);
verifyEqual(tc, d.NumChannels, 2000);
verifyEqual(tc, d.PulseRateMax, c/(2*n*4000), 'RelTol', 1e-12);
verifyEqual(tc, d.Z(end), 1999*2);
verifyEqual(tc, d.BackscatterPower0, base.BackscatterPower0, 'RelTol', 1e-12);

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, Attenuation=0.35);
verifyEqual(tc, d.AlphaPower, 0.35*log(10)/10/1e3, 'RelTol', 1e-12);
verifyEqual(tc, d.BackscatterPower0, base.BackscatterPower0, 'RelTol', 1e-12);   % S*alpha is fixed by the backscatter coefficient

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, GroupIndex=1.5);
verifyEqual(tc, d.GroupVelocity, c/1.5, 'RelTol', 1e-12);
verifyEqual(tc, d.PulseWidth, 2*1.5*10/c, 'RelTol', 1e-12);
verifyEqual(tc, d.SamplingRate, c/(2*1.5*2), 'RelTol', 1e-12);
verifyEqual(tc, d.ChannelSpacing, 2, 'RelTol', 1e-12);
verifyEqual(tc, d.Resolution, 10, 'RelTol', 1e-12);
verifyEqual(tc, d.PulseRateMax, c/(2*1.5*2000), 'RelTol', 1e-12);

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, PeakPower=0.2);
verifyEqual(tc, d.BackscatterPower0, 2*base.BackscatterPower0, 'RelTol', 1e-12);
verifyEqual(tc, d.SNR, base.SNR + 10*log10(2), 'AbsTol', 1e-10);
verifyEqual(tc, d.NoisePower, base.NoisePower, 'RelTol', 1e-12);

tau = 49e-9;
d = dasim.device("generic", FiberLength=2000, PulseRate=2000, PulseWidth=tau);
verifyEqual(tc, d.Resolution, (c/n)*tau/2, 'RelTol', 1e-12);
verifyEqual(tc, d.WindowSamples, round(d.Resolution/2));
verifyEqual(tc, d.NoisePower, 2e-10*(1/tau)/1e8, 'RelTol', 1e-12);           % noise ~ 1/pulse width
verifyEqual(tc, d.BackscatterPower0, P0*10^(-8.2)*tau/1e-9, 'RelTol', 1e-12); % backscatter ~ pulse width
verifyEqual(tc, d.Source.Resolution, "DERIVED");
verifyEqual(tc, d.Source.PulseWidth, "user");

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, Resolution=5);
verifyEqual(tc, d.PulseWidth, 2*n*5/c, 'RelTol', 1e-12);
verifyEqual(tc, d.WindowSamples, round(5/2));
verifyEqual(tc, d.NoisePower, 2*base.NoisePower, 'RelTol', 1e-12);
verifyEqual(tc, d.BackscatterPower0, base.BackscatterPower0/2, 'RelTol', 1e-12);

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, SamplingRate=102e6);
verifyEqual(tc, d.ChannelSpacing, (c/n)/(2*102e6), 'RelTol', 1e-12);
verifyEqual(tc, d.NumChannels, floor(2000/d.ChannelSpacing));
verifyEqual(tc, d.GaugeSamples, round(20/d.ChannelSpacing));

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, ChannelSpacing=1);
verifyEqual(tc, d.SamplingRate, c/(2*n*1), 'RelTol', 1e-12);
verifyEqual(tc, d.NumChannels, 2000);
verifyEqual(tc, d.GaugeSamples, 20);
verifyEqual(tc, d.FineSpacing, 0.25, 'RelTol', 1e-12);

d = dasim.device("generic", FiberLength=2000, PulseRate=1000);
verifyEqual(tc, d.MaxVibrationFrequency, 500);

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, GaugeLength=40);
verifyEqual(tc, d.GaugeSamples, 20);

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, NoisePower=1e-10);
verifyEqual(tc, d.SNR, 10*log10(base.BackscatterPower0/1e-10), 'AbsTol', 1e-10);
verifyEqual(tc, d.Source.NoisePower, "user");

d = dasim.device("generic", FiberLength=2000, PulseRate=2000, SNR=20);
verifyEqual(tc, d.NoisePower, base.BackscatterPower0/100, 'RelTol', 1e-12);
verifyEqual(tc, d.SNR, 20, 'AbsTol', 1e-10);
end

function testSourceTagsAreSet(tc)
d = dasim.device("generic", FiberLength=2000, PulseRate=2000);
fn = fieldnames(d);
for i = 1:numel(fn)
    if strcmp(fn{i}, 'Source'), continue; end
    verifyTrue(tc, isfield(d.Source, fn{i}) && strlength(d.Source.(fn{i})) > 0, ['no source tag for ' fn{i}]);
end
verifyEqual(tc, d.Source.FiberLength, "user");
verifyEqual(tc, d.Source.Attenuation, "[ASSUMED]");
verifyEqual(tc, d.Source.GroupIndex, "[TYPICAL: Corning SMF-28 Ultra, PI-1424]");
verifyEqual(tc, d.Source.BackscatterCoefficient, "[TYPICAL: Corning SMF-28 Ultra, PI-1424]");
verifyEqual(tc, d.Source.Oversampling, "[SIM SETTING]");
verifyEqual(tc, d.Source.Z, "DERIVED");
end

%% ---------------------------------------------------------------- the devices of Step 3 build and make physical sense
function testStep3DevicesBuild(tc)
d1 = dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10);
d2 = dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10, Resolution=5, ChannelSpacing=1, PeakPower=0.2);
d3 = dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=20, Wavelength=1310e-9, Attenuation=0.35);
verifyEqual(tc, [d1.NumChannels d2.NumChannels d3.NumChannels], [200 400 200]);
verifyEqual(tc, [d1.GaugeSamples d2.GaugeSamples d3.GaugeSamples], [5 10 10]);
verifyEqual(tc, [d1.WindowSamples d2.WindowSamples d3.WindowSamples], [5 5 5]);
verifyGreaterThan(tc, d3.StrainPhaseFactor, d1.StrainPhaseFactor);     % shorter wavelength: more phase per metre
end

%% ---------------------------------------------------------------- invalid cases
function testPulseRateAtOrAboveLimit(tc)
c = tc.TestData.c;  n = 1.4682;  L = 2000;  lim = c/(2*n*L);
verifyError(tc, @() dasim.device("generic", FiberLength=L, PulseRate=lim), 'dasim:device:pulseRateTooHigh');
verifyError(tc, @() dasim.device("generic", FiberLength=L, PulseRate=lim*1.01), 'dasim:device:pulseRateTooHigh');
d = dasim.device("generic", FiberLength=L, PulseRate=lim*(1 - 1e-9));         % just below is allowed
verifyLessThan(tc, d.PulseRate, d.PulseRateMax);
% the default pulse rate (2000 Hz) is too high for a 100 km fibre
verifyError(tc, @() dasim.device("generic", FiberLength=100e3), 'dasim:device:pulseRateTooHigh');
end

function testPulseShorterThanOneSample(tc)
verifyError(tc, @() dasim.device("generic", FiberLength=2000, PulseRate=2000, Resolution=1), 'dasim:device:pulseShorterThanSample');
verifyError(tc, @() dasim.device("generic", FiberLength=2000, PulseRate=2000, PulseWidth=5e-9), 'dasim:device:pulseShorterThanSample');
verifyError(tc, @() dasim.device("generic", FiberLength=2000, PulseRate=2000, ChannelSpacing=20), 'dasim:device:pulseShorterThanSample');
d = dasim.device("generic", FiberLength=2000, PulseRate=2000, Resolution=2);   % exactly one sample is allowed
verifyEqual(tc, d.WindowSamples, 1);
end

function testEventOutsideFiber(tc)
d = dasim.device("generic", FiberLength=2000, PulseRate=2000);
verifyError(tc, @() dasim.internal.checkEventInside(d, 5, 30, "vehicle"), 'dasim:event:outsideFiber');       % starts before 0
verifyError(tc, @() dasim.internal.checkEventInside(d, 1995, 30, "vehicle"), 'dasim:event:outsideFiber');    % ends after the fibre
verifyError(tc, @() dasim.internal.checkEventInside(d, 5000, 5, "walking"), 'dasim:event:outsideFiber');
verifyError(tc, @() dasim.internal.checkEventInside(d, -10, 5, "walking"), 'dasim:event:outsideFiber');
dasim.internal.checkEventInside(d, 400, 10, "sine");                                  % inside: no error
dasim.internal.checkEventInside(d, 15, 30, "vehicle");                                % touches 0 exactly: allowed
dasim.internal.checkEventInside(d, 1985, 30, "vehicle");                              % touches the end exactly
end

function testBothMembersOfAnOrPair(tc)
verifyError(tc, @() dasim.device("generic", PulseRate=2000, PulseWidth=1e-7, Resolution=10), 'dasim:device:orPair');
verifyError(tc, @() dasim.device("generic", PulseRate=2000, SamplingRate=5e7, ChannelSpacing=2), 'dasim:device:orPair');
verifyError(tc, @() dasim.device("generic", PulseRate=2000, NoisePower=1e-11, SNR=30), 'dasim:device:orPair');
end

function testMemoryLimit(tc)
d = dasim.device("generic", PulseRate=2000);                       % 20 km, 10000 channels
gb = dasim.internal.checkMemory(d, 2);                             % 2 s: 10000 x 4000 x 8 B = 0.32 GB, x MemoryFactor
verifyEqual(tc, gb, d.MemoryFactor*10000*4000*8/1e9, 'RelTol', 1e-12);
verifyError(tc, @() dasim.internal.checkMemory(d, 500), 'dasim:device:memory');
verifyError(tc, @() dasim.internal.checkMemory(d, 1e-5), 'dasim:device:durationTooShort');
end

function testOtherBadInputs(tc)
verifyError(tc, @() dasim.device("no_such_profile"), 'dasim:device:unknownProfile');
verifyError(tc, @() dasim.device("generic", FiberLength=-5), 'dasim:device:badValue');
verifyError(tc, @() dasim.device("generic", Wavelength=0), 'dasim:device:badValue');
verifyError(tc, @() dasim.device("generic", PulseRate=[1 2]), 'dasim:device:badValue');
verifyError(tc, @() dasim.device("generic", Attenuation=NaN), 'dasim:device:badValue');
verifyError(tc, @() dasim.device("generic", NoSuchField=1), 'MATLAB:TooManyInputs');           % unknown option (message lists valid names)
verifyError(tc, @() dasim.device("generic", FiberLength=2000, PulseRate=2000, GaugeLength=0.5), 'dasim:device:gaugeTooShort');
verifyError(tc, @() dasim.device("generic", FiberLength=20, PulseRate=2000), 'dasim:device:fiberTooShort');
end

function testProfileFilesAreChecked(tc)
root = tc.TestData.root;
% the empty template must refuse to load
verifyError(tc, @() dasim.device(fullfile(root, 'profiles', 'template.json')), 'dasim:device:profileNotFilled');
% a value without a valid tag is refused
raw = jsondecode(fileread(fullfile(root, 'profiles', 'generic.json')));
f = [tempname '.json'];  cleaner = onCleanup(@() delete(f));
bad = raw;  bad.parameters.Wavelength.tag = "";
writelines(string(jsonencode(bad)), f);
verifyError(tc, @() dasim.device(f), 'dasim:device:badTag');
bad = raw;  bad.parameters.Wavelength.tag = "[TYPICAL: ]";
writelines(string(jsonencode(bad)), f);
verifyError(tc, @() dasim.device(f), 'dasim:device:badTag');
% both members of a pair in the profile file
bad = raw;  bad.parameters.PulseWidth.value = 1e-7;  bad.parameters.PulseWidth.tag = "[ASSUMED]";
writelines(string(jsonencode(bad)), f);
verifyError(tc, @() dasim.device(f), 'dasim:device:orPair');
% a valid copy loads (also by path)
writelines(string(jsonencode(raw)), f);
d = dasim.device(f, FiberLength=2000, PulseRate=2000);
verifyEqual(tc, d.Resolution, 10, 'RelTol', 1e-12);
end

%% ---------------------------------------------------------------- toolbox rules
function testSilentAndNoGlobalSideEffects(tc)
s0 = rng;
out = evalc('d = dasim.device("generic", FiberLength=2000, PulseRate=2000);');  %#ok<NASGU>
verifyEmpty(tc, out);
verifyEqual(tc, rng, s0);                                                      % global random stream untouched
out = evalc('dasim.device("generic", FiberLength=2000, PulseRate=2000, Verbose=true);');
verifyNotEmpty(tc, out);                                                       % Verbose prints the table
end

function testToolboxCheckCanDetectAToolbox(tc)
% positive control: the checker used below must flag a file that calls butter (Signal Processing Toolbox)
assumeTrue(tc, exist('butter', 'file') > 0, 'the Signal Processing Toolbox is not installed here, so the checker cannot name it');
d = tempname;  mkdir(d);  cleaner = onCleanup(@() rmdir(d, 's'));
f = fullfile(d, 'usesToolbox.m');
writelines(["function y = usesToolbox(x)"; "[b,a] = butter(2, 0.3);"; "y = filter(b, a, x);"; "end"], f);
[~, prods] = matlab.codetools.requiredFilesAndProducts(f);
verifyTrue(tc, any(string({prods.Name}) ~= "MATLAB"), 'checker did not detect butter');
end

function testBaseMatlabOnly(tc)
files = dir(fullfile(tc.TestData.root, '+dasim', '**', '*.m'));
paths = fullfile({files.folder}, {files.name});
[~, prods] = matlab.codetools.requiredFilesAndProducts(paths);
names = string({prods.Name});
verifyEmpty(tc, names(names ~= "MATLAB"), 'toolbox uses a MATLAB toolbox: ' + strjoin(names, ", "));
% forbidden calls (text scan, also catches calls in code paths that were not executed)
banned = ["clc", "clear", "close all", "parfor", "butter", "filtfilt", "prctile", "decimate"];
for i = 1:numel(paths)
    txt = fileread(paths{i});
    code = regexprep(txt, '%[^\n]*', '');                                      % drop comments
    for b = banned
        hit = ~isempty(regexp(code, "(^|[^\w.])" + b + "(\s*\(|\s*;|\s*$|\s+)", 'once', 'lineanchors'));
        verifyFalse(tc, hit, sprintf('%s uses %s', files(i).name, b));
    end
end
end
