function out = importRecording(source, opts)
%DASIM.IMPORTRECORDING  A real (or any measured) recording in the structure that dasim.process returns.
%
%   out = dasim.importRecording(X, SamplingRate=500, ChannelSpacing=1.02)
%   out = dasim.importRecording(X, SamplingRate=500, ChannelSpacing=1, GaugeLength=10, Units="m")
%   out = dasim.importRecording("file.h5", Dataset="/Acquisition/Raw[0]/RawData", SamplingRate=20000, ChannelSpacing=1.02, ...
%                               Channels=[100 400], Samples=[1 160000], Decimate=40, RemoveMean=true)
%   hit = dasim.detect(out);   dasim.plotWaterfall(out, hit)          % unchanged
%
%   X is a matrix [channels x time] (Orientation="channels-by-time", default) or [time x channels] (Orientation="time-by-channels").
%   For an HDF5 file the dataset is read as MATLAB sees it (h5read); Channels=[first last] and Samples=[first last] (1-based, in the
%   MATLAB dimensions after Orientation is applied) read only that part: a recording can be much larger than memory.
%
%   WHAT YOU MUST GIVE: SamplingRate [Hz] (slow-time sampling rate of the matrix: the pulse rate, or the rate after your own decimation) and
%   ChannelSpacing [m]. Nothing else is needed by dasim.detect, dasim.plotWaterfall or dasim.calibrateThreshold(Background=...).
%   WHAT MAY BE UNKNOWN: GaugeLength [m] and Units. If you do not give them they are stored as "unknown" and are NEVER guessed. A function that
%   needs them stops with an error (dasim:importRecording:unknownGauge / unknownUnits via dasim.internal.requireKnown).
%   Units: "m" (elongation, the unit of dasim.process), "nm" (converted to m), or any other text ("strain", "strain_rate", "rad", "counts", ...),
%   which is stored as given and not converted. Scores of dasim.detect are ratios and do not depend on the unit.
%
%   OPTIONS (all off by default, applied in this order)
%     UnwrapPeriod=65536   undo wraps of integer counts (jumps of about one period between samples)
%     Decimate=40          low-pass (FFT, 0.4 of the new Nyquist) and keep every 40th sample; SamplingRate is the rate BEFORE this
%     RemoveMean=true      subtract the mean of every channel
%   The signal is NOT converted to elongation: if you give counts, out.dL holds counts. The name dL is kept so that the same functions work.
%
%   out.dL [channels x time] single    out.z [m] = (0:N-1)*ChannelSpacing (position of each channel as given; no gauge shift, no kernel shift)
%   out.t [s]   out.fs [Hz]   out.rms   out.act (std after removing < ~5 Hz, as dasim.process)   out.ChannelSpacing   out.GaugeLength   out.Units
%   out.MaxDL (NaN: unknown for an imported recording)   out.PositionShift = 0   out.PositionCorrection = false   out.Source = "imported"
%   out.dev  small struct: Profile "imported", PulseRate, ChannelSpacing, GaugeLength (what process outputs carry that is known here)
%
%   Example
%     out = dasim.importRecording(1e-9*randn(100, 2000), SamplingRate=500, ChannelSpacing=1);  hit = dasim.detect(out);
%
%   LIMITS. Gauge length and units that you do not give are stored as unknown and never guessed.
%
%   See also dasim.checkQuiet, dasim.detect, dasim.noiseFromRecording, dasim.evaluate.

arguments
    source
    opts.SamplingRate = []
    opts.ChannelSpacing = []
    opts.GaugeLength = "unknown"
    opts.Units (1,1) string = "unknown"
    opts.Dataset (1,1) string = ""
    opts.Orientation (1,1) string {mustBeMember(opts.Orientation, ["channels-by-time" "time-by-channels"])} = "channels-by-time"
    opts.Channels (1,2) double = [NaN NaN]
    opts.Samples (1,2) double = [NaN NaN]
    opts.UnwrapPeriod (1,1) double = 0
    opts.Decimate (1,1) double {mustBePositive, mustBeInteger} = 1
    opts.RemoveMean (1,1) logical = false
end
if isempty(opts.SamplingRate)
    error('dasim:importRecording:noSamplingRate', 'SamplingRate [Hz] is required: the sampling rate of the time axis of the data.');
end
if isempty(opts.ChannelSpacing)
    error('dasim:importRecording:noChannelSpacing', 'ChannelSpacing [m] is required: the distance between neighbouring channels.');
end
for k = ["SamplingRate" "ChannelSpacing"]
    v = opts.(k);
    if ~(isnumeric(v) && isscalar(v) && isfinite(v) && v > 0)
        error('dasim:importRecording:badValue', '%s must be one positive finite number (it was not). Give for example %s=500.', k, k);
    end
end
gauge = opts.GaugeLength;
if isstring(gauge) || ischar(gauge)
    if ~strcmpi(string(gauge), "unknown")
        error('dasim:importRecording:badGauge', 'GaugeLength must be a positive number of metres or "unknown".');
    end
    gauge = "unknown";
elseif ~(isnumeric(gauge) && isscalar(gauge) && isfinite(gauge) && gauge > 0)
    error('dasim:importRecording:badGauge', 'GaugeLength must be a positive number of metres or "unknown".');
end
units = strip(opts.Units);
if strlength(units) == 0 || lower(units) == "unknown", units = "unknown"; end

%% ---- read ----
tByC = opts.Orientation == "time-by-channels";
if isstring(source) || ischar(source)
    file = string(source);
    if ~isfile(file), error('dasim:importRecording:noFile', 'File %s not found. Check the path (relative paths start in the current folder, see pwd).', file); end
    if opts.Dataset == "", error('dasim:importRecording:noDataset', 'For an HDF5 file give Dataset="/path/in/file".'); end
    sz = h5info(file, opts.Dataset).Dataspace.Size;            % MATLAB dimensions
    if numel(sz) ~= 2, error('dasim:importRecording:badShape', 'Dataset must be two-dimensional (size %s).', mat2str(sz)); end
    nC = sz(1 + tByC);  nT = sz(2 - tByC);
    [c0, c1] = range(opts.Channels, nC, 'Channels');  [s0, s1] = range(opts.Samples, nT, 'Samples');
    if tByC
        X = h5read(file, opts.Dataset, [s0 c0], [s1 - s0 + 1, c1 - c0 + 1]).';
    else
        X = h5read(file, opts.Dataset, [c0 s0], [c1 - c0 + 1, s1 - s0 + 1]);
    end
elseif isnumeric(source) && ismatrix(source)
    X = source;
    if tByC, X = X.'; end
    [c0, c1] = range(opts.Channels, size(X, 1), 'Channels');  [s0, s1] = range(opts.Samples, size(X, 2), 'Samples');
    X = X(c0:c1, s0:s1);
else
    error('dasim:importRecording:badSource', 'Source must be a numeric matrix or the name of an HDF5 file.');
end
if size(X, 1) < 3 || size(X, 2) < 8
    error('dasim:importRecording:tooSmall', 'The recording has %d channels x %d samples: too small.', size(X, 1), size(X, 2));
end
if ~all(isfinite(X(:)))
    error('dasim:importRecording:notFinite', 'The data contain NaN or Inf: remove or interpolate them first (not done silently).');
end
X = double(X);

%% ---- optional steps ----
if opts.UnwrapPeriod > 0
    wraps = round(diff(X, 1, 2) / opts.UnwrapPeriod);
    X = X - opts.UnwrapPeriod * [zeros(size(X, 1), 1), cumsum(wraps, 2)];
end
if opts.RemoveMean, X = X - mean(X, 2); end
fs = opts.SamplingRate;
if opts.Decimate > 1
    X = dasim.internal.decimateFft(X, fs, opts.Decimate, 2);
    fs = fs / opts.Decimate;
end
if lower(units) == "nm", X = X * 1e-9;  units = "m"; end

%% ---- structure of dasim.process ----
n = size(X, 2);
out.dL = single(X);
X = [];
out.z = (0:size(out.dL, 1) - 1) * opts.ChannelSpacing;
out.zUncorrected = out.z;
out.PositionShift = 0;
out.t  = (0:n - 1) / fs;
out.fs = fs;
out.rms = std(double(out.dL), 0, 2);
K = max(1, round(fs / 5));
out.act = std(double(out.dL) - movmean(double(out.dL), K, 2), 0, 2);
out.MaxDL = NaN;
out.dev = struct('Profile', "imported", 'PulseRate', fs, 'ChannelSpacing', opts.ChannelSpacing, 'GaugeLength', gauge);
out.PositionCorrection = false;
out.Source = "imported";
out.Units = units;
out.GaugeLength = gauge;
out.ChannelSpacing = opts.ChannelSpacing;
end

function [a, b] = range(r, n, name)
if all(isnan(r)), a = 1; b = n; return, end
if any(isnan(r)) || r(1) < 1 || r(2) > n || r(1) > r(2) || any(r ~= fix(r))
    error('dasim:importRecording:badRange', '%s=[%g %g] must be integers with 1 <= first <= last <= %d.', name, r(1), r(2), n);
end
a = r(1);  b = r(2);
end
