function T = adDraw(file, seed, idOffset)
%ADDRAW  The 200 random settings and the 20 hand-chosen settings of validation/ANY_DEVICE_RULES.md. Fixed seed; nothing is removed after a run.
%   T = adDraw()            table of 220 settings (ID 1-200 random, 201-220 hand-chosen)
%   T = adDraw(csvFile)     also writes it
if nargin < 1, file = ""; end
if nargin < 2, seed = 7700001; end
if nargin < 3, idOffset = 0; end
c = 299792458;
s = RandStream('mt19937ar', 'Seed', seed);
u = @() rand(s);
lu = @(a, b) exp(log(a) + (log(b) - log(a)) * u());
types = ["sine" "walking" "digging" "vehicle" "running" "climbing" "animal"];
movable = ["sine" "walking" "running" "animal" "vehicle"];
rows = struct([]);
for i = 1:200
    r.ID = idOffset + i;  r.Group = "random";
    r.Wavelength = 1530e-9 + 35e-9 * u();
    r.FiberLength = lu(200, 50000);
    r.Attenuation = 0.17 + 0.18 * u();
    r.GroupIndex = 1.44 + 0.04 * u();
    r.PeakPower = lu(0.01, 1);
    r.Resolution = lu(1, 50);
    r.ChannelSpacing = max(min(max(r.Resolution * lu(0.1, 1.2), 0.25), 10), r.FiberLength / 20000);
    prmax = c / (2 * r.GroupIndex * r.FiberLength);
    r.PulseRate = min(max(100, lu(0.01, 0.95) * prmax), 20000);
    r.GaugeLength = lu(1, 100);
    if u() < 0.5, r.SNR = NaN; u(); else, r.SNR = 40 * u(); end
    r.Type = types(1 + floor(7 * u()));
    nearEnd = u() < 0.2;  a = u();  endSide = u() < 0.5;
    if nearEnd
        d = 2 * r.GaugeLength * a;
        if endSide, r.Position = d; else, r.Position = r.FiberLength - d; end
    else
        r.Position = r.FiberLength * (0.05 + 0.9 * a);
    end
    wdef = u() < 0.5;  w = lu(1, 50);
    if wdef, r.Width = NaN; else, r.Width = w; end
    r.Coupling = lu(0.3, 5);
    mv = u() < 0.4;  sp = 0.5 + 14.5 * u();  dr = 1 - 2 * (u() < 0.5);
    if mv && any(r.Type == movable), r.Speed = sp; r.Direction = dr; else, r.Speed = 0; r.Direction = 1; end
    r.Duration = 0.5 + 3.5 * u();
    r.Frequency = lu(1, 0.4 * r.PulseRate);
    r.Type2 = "";  r.Position2 = NaN;
    rows = [rows; r]; %#ok<AGROW>
end
% 20 hand-chosen difficult settings (listed in the rules before the run)
base = rows(1);
base.Wavelength = 1550e-9; base.FiberLength = 1000; base.Attenuation = 0.2; base.GroupIndex = 1.468; base.PeakPower = 0.1;
base.Resolution = 10; base.ChannelSpacing = 2; base.PulseRate = 2000; base.GaugeLength = 20; base.SNR = NaN; base.Type = "walking";
base.Position = 500; base.Width = NaN; base.Coupling = 1; base.Speed = 0; base.Direction = 1; base.Duration = 1; base.Frequency = 50;
base.Type2 = ""; base.Position2 = NaN; base.Group = "hand";
H = {};
H{1}  = struct('GaugeLength', 2);                                         % gauge length = one channel spacing
H{2}  = struct('FiberLength', 60, 'Position', 30, 'GaugeLength', 10, 'Resolution', 4, 'ChannelSpacing', 1);   % very short fibre
H{3}  = struct('FiberLength', 50000, 'ChannelSpacing', 10, 'Resolution', 20, 'PulseRate', 0.95 * c / (2 * 1.468 * 50000), 'Position', 25000, 'GaugeLength', 40, 'Duration', 0.5);   % longest fibre, highest allowed pulse rate
H{4}  = struct('Position', 2.5);                                            % event section touching the first channel
H{5}  = struct('Position', 997.5);                                         % event at the last channel
H{6}  = struct('Type', "digging", 'Position', 500, 'Type2', "digging", 'Position2', 510, 'GaugeLength', 50);   % two events closer than the gauge length
H{7}  = struct('PulseRate', 0.99 * c / (2 * 1.468 * 1000));               % pulse rate 1 % below the limit
H{8}  = struct('PulseRate', 100, 'Type', "vehicle", 'Duration', 4);       % lowest pulse rate
H{9}  = struct('Resolution', 2, 'ChannelSpacing', 2);                     % resolution = channel spacing
H{10} = struct('FiberLength', 400, 'GaugeLength', 200, 'Position', 200);  % gauge length half of the fibre
H{11} = struct('SNR', 0);                                                 % SNR 0 dB at the start
H{12} = struct('SNR', 40);                                                % SNR 40 dB
H{13} = struct('FiberLength', 40000, 'Attenuation', 0.35, 'ChannelSpacing', 8, 'Resolution', 16, 'PulseRate', 1000, 'Position', 20000, 'GaugeLength', 40, 'Duration', 0.5);   % long, lossy
H{14} = struct('PeakPower', 1, 'Resolution', 1, 'ChannelSpacing', 1, 'GaugeLength', 4);     % highest power, shortest pulse
H{15} = struct('PeakPower', 0.01, 'Resolution', 50, 'ChannelSpacing', 5, 'GaugeLength', 50);% lowest power, longest pulse
H{16} = struct('Wavelength', 1530e-9);
H{17} = struct('Wavelength', 1565e-9);
H{18} = struct('Type', "sine", 'Frequency', 900, 'PulseRate', 2000);      % vibration frequency 0.45 of the pulse rate
H{19} = struct('Type', "walking", 'Speed', 15, 'Position', 500);          % fast mover
H{20} = struct('Type', "digging", 'Coupling', 5, 'Width', 3);             % strongest coupling, narrow section
for k = 1:20
    r = base;  r.ID = idOffset + 200 + k;
    f = fieldnames(H{k});
    for j = 1:numel(f), r.(f{j}) = H{k}.(f{j}); end
    rows = [rows; r]; %#ok<AGROW>
end
T = struct2table(rows);
if strlength(file) > 0, writetable(T, file); end
end
