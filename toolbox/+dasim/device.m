function dev = device(profile, opts)
%DASIM.DEVICE  Interrogator + fibre description with all derived values.
%
%   dev = dasim.device("generic")
%   dev = dasim.device("generic", FiberLength=2000, PulseRate=2000)
%   dev = dasim.device("path/to/my_profile.json", Resolution=5)
%
%   Adapted from DAS-Simulation das_params.m + params.m (merged; same formulas, vendor block
%   replaced by profiles/*.json). Units are SI unless stated.
%
%   Fields you can change (Name=Value):
%     Wavelength [m]   FiberLength [m]   Attenuation [dB/km]   GroupIndex   PeakPower [W]
%     PulseWidth [s]  OR  Resolution [m]               (give at most one)
%     SamplingRate [Hz] OR ChannelSpacing [m]          (give at most one)
%     PulseRate [Hz]   GaugeLength [m]
%     NoisePower [W]  OR  SNR [dB at the fibre start]  (give at most one)
%     Verbose (true prints the parameter table)
%
%   dev.Source.<Field> holds the tag of every value: [TYPICAL: source], [ASSUMED], [SIM SETTING],
%   "user" (you changed it) or "DERIVED".
%
%   Example
%     dev = dasim.device("generic", FiberLength=1000, PulseRate=2000, GaugeLength=10);  dasim.about
%
%   LIMITS. Every default carries a tag in the profile (TYPICAL, ASSUMED, SIM SETTING); change the values that matter for your system.
%
%   See also dasim.simulate, dasim.event, dasim.fiber.

arguments
    profile (1,1) string = "generic"
    opts.Wavelength = []
    opts.FiberLength = []
    opts.Attenuation = []
    opts.GroupIndex = []
    opts.PeakPower = []
    opts.PulseWidth = []
    opts.Resolution = []
    opts.SamplingRate = []
    opts.ChannelSpacing = []
    opts.PulseRate = []
    opts.GaugeLength = []
    opts.NoisePower = []
    opts.SNR = []
    opts.Verbose (1,1) logical = false
end

prof = dasim.internal.loadProfile(profile);
v = prof.value;  src = prof.tag;

%% ---- user changes ----
userKeys = {'Wavelength','FiberLength','Attenuation','GroupIndex','PeakPower','PulseWidth','Resolution', ...
            'SamplingRate','ChannelSpacing','PulseRate','GaugeLength','NoisePower','SNR'};
given = false(size(userKeys));
for i = 1:numel(userKeys)
    k = userKeys{i};  x = opts.(k);
    if isempty(x), continue; end
    if ~(isnumeric(x) && isscalar(x) && isreal(x) && isfinite(x))
        error('dasim:device:badValue', '%s must be one finite real number (not NaN, Inf, complex or a vector); check the value given for %s.', k, k);
    end
    if ~strcmp(k, 'SNR') && x <= 0
        error('dasim:device:badValue', '%s must be positive (got %g). Give a value above 0 (see help dasim.device for the unit).', k, x);
    end
    given(i) = true;
end
isGiven = @(k) any(strcmp(userKeys(given), k));
if isGiven('PulseWidth') && isGiven('Resolution')
    error('dasim:device:orPair', 'Give PulseWidth OR Resolution, not both (they determine each other).');
end
if isGiven('SamplingRate') && isGiven('ChannelSpacing')
    error('dasim:device:orPair', 'Give SamplingRate OR ChannelSpacing, not both (they determine each other).');
end
if isGiven('NoisePower') && isGiven('SNR')
    error('dasim:device:orPair', 'Give NoisePower OR SNR, not both (they determine each other).');
end
for i = find(given)
    k = userKeys{i};
    v.(k) = opts.(k);  src.(k) = "user";
end
% a user value replaces the profile's member of the same pair (and the other member is dropped)
if isGiven('PulseWidth'),     v.Resolution = [];     end
if isGiven('Resolution'),     v.PulseWidth = [];     end
if isGiven('SamplingRate'),   v.ChannelSpacing = []; end
if isGiven('ChannelSpacing'), v.SamplingRate = [];   end
if isGiven('NoisePower'),     v.SNR = [];            end
if isGiven('SNR'),            v.NoisePower = [];     end

% every number except the two in dB must be positive, also when it comes from the profile
for k = setdiff(dasim.internal.profileKeys(), {'SNR', 'BackscatterCoefficient', 'PulseShape'})
    x = v.(k{1});
    if ~isempty(x) && x <= 0
        error('dasim:device:badValue', '%s must be positive (got %g). Give a value above 0 (see help dasim.device for the unit).', k{1}, x);
    end
end

% impossible values of physical quantities (usually a wrong unit): stop with the correction
if v.Wavelength < 0.4e-6 || v.Wavelength > 2.5e-6
    error('dasim:device:badValue', 'Wavelength %.4g m is not the wavelength of light in a fibre (0.4 to 2.5 micrometres). Give it in metres, for example Wavelength=1550e-9.', v.Wavelength);
end
if v.GroupIndex <= 1 || v.GroupIndex > 2.5
    error('dasim:device:badValue', 'GroupIndex %.4g is impossible: light in glass is slower than in vacuum, so the index is above 1 (about 1.45-1.47 for silica fibre). Check the value and its unit.', v.GroupIndex);
end
if ~isempty(prof.referenceWavelength) && abs(v.Wavelength - prof.referenceWavelength) > 1e-9 * prof.referenceWavelength
    warning('dasim:device:wavelengthNotUpdated', ...
        ['Wavelength %.6g nm differs from %.6g nm, where GroupIndex and BackscatterCoefficient of profile "%s" hold. ' ...
         'They are NOT updated: set them yourself if they matter.'], ...
        v.Wavelength*1e9, prof.referenceWavelength*1e9, prof.name);
end

%% ---- derived values (formulas of das_params.m / params.m) ----
c  = 299792458;
n  = v.GroupIndex;
vg = c / n;                                         % light speed in fibre [m/s]

if ~isempty(v.PulseWidth), tau = v.PulseWidth; else, tau = 2*n*v.Resolution/c; end
dz_res = vg * tau / 2;                              % spatial resolution [m]

if ~isempty(v.SamplingRate), fs = v.SamplingRate; else, fs = c/(2*n*v.ChannelSpacing); end
dz_adc = vg / (2*fs);                               % channel spacing [m]

if dz_res < dz_adc*(1 - 1e-9)
    error('dasim:device:pulseShorterThanSample', ...
        'Pulse is shorter than one sample: resolution %.4g m < channel spacing %.4g m (pulse width %.4g ns). Lengthen the pulse or reduce the channel spacing.', ...
        dz_res, dz_adc, tau*1e9);
end

L = v.FiberLength;
T_rt    = 2 * L / vg;                               % round-trip time [s]
PRF_max = 1 / T_rt;                                 % = c/(2 n L)
if v.PulseRate >= PRF_max
    error('dasim:device:pulseRateTooHigh', ...
        'PulseRate %.6g Hz is at or above c/(2nL) = %.6g Hz for a %.6g m fibre (pulses would overlap). Lower PulseRate or shorten the fibre.', ...
        v.PulseRate, PRF_max, L);
end

G  = round(v.GaugeLength / dz_adc);                 % gauge length in samples
Nw = round(dz_res / dz_adc);                        % averaging window = one pulse [samples]
Nz = floor(L / dz_adc);                             % samples per trace
if G < 1
    error('dasim:device:gaugeTooShort', 'GaugeLength %.4g m is shorter than one channel spacing (%.4g m). Use a gauge length of at least %.4g m, or a finer ChannelSpacing.', ...
        v.GaugeLength, dz_adc, dz_adc);
end
if Nz <= G + Nw
    error('dasim:device:fiberTooShort', 'FiberLength %.4g m is too short for gauge %.4g m and resolution %.4g m (only %d samples). Lengthen the fibre, or shorten GaugeLength and Resolution; check that the lengths are in metres.', ...
        L, v.GaugeLength, dz_res, Nz);
end
if ~any(strcmpi(v.PulseShape, {'rect', 'gauss'}))
    error('dasim:device:badValue', 'PulseShape must be "rect" or "gauss" (got "%s").', v.PulseShape);
end

if v.Attenuation > 1
    warning('dasim:device:implausible', 'Attenuation %.4g dB/km is far above that of single-mode fibre (0.17-0.35 dB/km at 1550 nm); the unit is dB per km, not dB per m. Check the value.', v.Attenuation);
end
if v.PeakPower > 10
    warning('dasim:device:implausible', 'PeakPower %.4g W is far above what a fibre carries in a pulse (the instruments in the literature use well below 10 W; nonlinear effects set in). The unit is W, not mW. Check the value.', v.PeakPower);
end
if fs > 10e9
    warning('dasim:device:implausible', 'ChannelSpacing %.4g m means a sampling rate of %.3g GHz, above what a digitiser reaches. Check the unit: ChannelSpacing is in metres.', dz_adc, fs/1e9);
end
if v.ScatterersPerMetre * dz_res < 10
    warning('dasim:device:fewScatterers', ['A resolution of %.4g m holds only %.1f scatterers (ScatterersPerMetre = %g): the speckle statistics of the simulation are then not those of a real fibre, ' ...
        'and some channels receive no light at all (their elongation is returned as zero). Use a resolution of at least %.3g m, or raise ScatterersPerMetre.'], dz_res, v.ScatterersPerMetre * dz_res, v.ScatterersPerMetre, 10 / v.ScatterersPerMetre);
end
alpha_dB = v.Attenuation;
alpha    = alpha_dB / (10*log10(exp(1))) / 1e3;     % power attenuation [1/m]
R_bs     = v.BackscatterCoefficient;
S        = 10^(R_bs/10) / (1e-9 * alpha * vg/2);    % capture factor, only S*alpha matters
P_bs0    = v.PeakPower * S * alpha * dz_res;        % mean backscattered power at z = 0 [W]

if ~isempty(v.NoisePower)
    P_noise = v.NoisePower;
    srcNoise = src.NoisePower;
elseif ~isempty(v.SNR)
    P_noise = P_bs0 / 10^(v.SNR/10);
    srcNoise = "DERIVED";
else
    P_noise = v.NoiseRefPower * ((1/tau) / v.NoiseRefBandwidth);   % noise ~ receiver bandwidth 1/tau
    srcNoise = "DERIVED";
end
SNR_dB = 10*log10(P_bs0 / P_noise);

%% ---- output ----
dev = struct();
dev.Profile        = prof.name;
dev.Wavelength     = v.Wavelength;
dev.FiberLength    = L;
dev.Attenuation    = alpha_dB;
dev.GroupIndex     = n;
dev.PeakPower      = v.PeakPower;
dev.PulseWidth     = tau;
dev.Resolution     = dz_res;
dev.SamplingRate   = fs;
dev.ChannelSpacing = dz_adc;
dev.PulseRate      = v.PulseRate;
dev.GaugeLength    = v.GaugeLength;
dev.NoisePower     = P_noise;
dev.SNR            = SNR_dB;
dev.BackscatterCoefficient = R_bs;
dev.NoiseRefPower      = v.NoiseRefPower;
dev.NoiseRefBandwidth  = v.NoiseRefBandwidth;
dev.StrainOpticFactor  = v.StrainOpticFactor;
dev.ScatterersPerMetre = v.ScatterersPerMetre;
dev.PulseShape     = v.PulseShape;
dev.Oversampling   = v.Oversampling;
dev.DefaultDuration = v.DefaultDuration;
dev.MemoryFactor   = v.MemoryFactor;
dev.MemoryLimitGB  = v.MemoryLimitGB;

% derived
dev.LightSpeed      = c;
dev.GroupVelocity   = vg;
dev.AlphaPower      = alpha;                         % [1/m]
dev.CaptureFactor   = S;
dev.BackscatterPower0 = P_bs0;
dev.RoundTripTime   = T_rt;
dev.PulseRateMax    = PRF_max;
dev.MaxVibrationFrequency = v.PulseRate / 2;         % Nyquist of the slow-time axis [Hz]
dev.StrainPhaseFactor = 4*pi*n*v.StrainOpticFactor / v.Wavelength;   % k_strain [rad/m]
dev.Beta            = 2*pi*n / v.Wavelength;         % [rad/m]
dev.GaugeSamples    = G;
dev.WindowSamples   = Nw;
dev.NumChannels     = Nz;
dev.FineSpacing     = dz_adc / v.Oversampling;
dev.Z               = (0:Nz-1) * dz_adc;

% sources of every field
S_ = struct();
for f = fieldnames(dev)'
    S_.(f{1}) = "DERIVED";
end
S_.Profile = "profile";
for f = fieldnames(src)'
    if isfield(S_, f{1}) && ~isempty(src.(f{1})) && strlength(src.(f{1})) > 0, S_.(f{1}) = src.(f{1}); end
end
% derived members of an OR pair are DERIVED, the member that was given keeps its tag
pairsDerived = {'PulseWidth','Resolution'; 'SamplingRate','ChannelSpacing'};
for r = 1:size(pairsDerived, 1)
    a = pairsDerived{r,1};  b = pairsDerived{r,2};
    if ~isempty(v.(a)), S_.(b) = "DERIVED"; else, S_.(a) = "DERIVED"; end
end
S_.NoisePower = srcNoise;
if isempty(v.SNR), S_.SNR = "DERIVED"; else, S_.SNR = src.SNR; end
dev.Source = S_;

if opts.Verbose
    dasim.internal.printDevice(dev, prof);
end
end
