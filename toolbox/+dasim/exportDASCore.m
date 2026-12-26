function info = exportDASCore(out, file, opts)
%DASIM.EXPORTDASCORE  Write a recording as an HDF5 file that DASCore (Python) opens directly.
%
%   dasim.exportDASCore(out, file)
%   dasim.exportDASCore(out, file, StartTime=datetime(2024,5,1,12,0,0,TimeZone="UTC"))
%   info = dasim.exportDASCore(out, file, Overwrite=true)
%
%   Inputs
%     out   recording from dasim.process or dasim.importRecording: out.dL [channels x time samples] (m), out.z [m], out.t [s] or out.fs [Hz].
%     file  name of the .h5 file to write.
%   Name-value options
%     StartTime  (datetime, default none)  time of the first sample. Without it the time axis is written as seconds from 0 (DASCore shows them as 1970-01-01 plus seconds).
%     Overwrite  (false)                   replace an existing file; without it an existing file is an error.
%   Outputs
%     info  struct: File, Dims, Size (time x distance as seen from Python), SamplingRate, ChannelSpacing, Version.
%
%   Layout (tested with DASCore 0.1.25): the root of the file holds the datasets /data (time x distance as seen from Python; MATLAB stores it channels x time), /time (seconds, double)
%   and /distance (metres, double) and the root attribute dims = "time,distance". In Python:  patch = dascore.read("file.h5")[0]  gives dims ('time', 'distance'), patch.data of shape
%   (samples, channels). The units of /data are metres of elongation for simulated recordings (attribute data_units); the toolbox version is stored in the attribute toolbox_version.
%   This is a different layout from dasim.makeDataset (labelled windows for a classifier); both are kept.
%
%   Example
%     out = dasim.process(dasim.simulate(dasim.device("generic", FiberLength=100, PulseRate=1000), dasim.event("walking", Position=50), Duration=1, Seed=1));
%     f = fullfile(tempdir, "walk_dascore.h5");  dasim.exportDASCore(out, f, Overwrite=true);
%
%   LIMITS. Writes one patch (one file = one recording, no gaps); a recording whose time axis is not regular is written as given. The file is read by DASCore through its generic HDF5 reader; DASCore versions
%   other than the one tested may read the attributes differently. No other vendor format is written.
%
%   See also dasim.process, dasim.importRecording, dasim.makeDataset.
arguments
    out (1,1) struct
    file (1,1) string
    opts.StartTime datetime = NaT
    opts.Overwrite (1,1) logical = false
end
if ~all(isfield(out, {'dL', 'z'})) || ~(isfield(out, 't') || isfield(out, 'fs'))
    error('dasim:exportDASCore:badInput', 'Give a recording with the fields dL, z and t or fs: the output of dasim.process or dasim.importRecording.');
end
X = double(out.dL);  [nc, nt] = size(X);
if numel(out.z) ~= nc
    error('dasim:exportDASCore:badInput', 'The recording has %d channels in dL but %d positions in z.', nc, numel(out.z));
end
if isfield(out, 't') && numel(out.t) == nt, t = double(out.t(:)); else, t = (0:nt-1).' / out.fs; end
if ~all(isfinite(X), 'all'), error('dasim:exportDASCore:nonFinite', 'The recording contains NaN or Inf values; remove or repair them before the export.'); end
if ~isnat(opts.StartTime)
    st = opts.StartTime;  if isempty(st.TimeZone), st.TimeZone = 'UTC'; end
    t = t - t(1) + posixtime(st);
end
if isfile(file)
    if ~opts.Overwrite, error('dasim:exportDASCore:exists', 'The file %s exists. Choose another name or add Overwrite=true.', file); end
    delete(file);
end
h5create(file, '/data', [nc nt], 'Datatype', 'double');  h5write(file, '/data', X);
h5create(file, '/time', nt, 'Datatype', 'double');  h5write(file, '/time', t);
h5create(file, '/distance', nc, 'Datatype', 'double');  h5write(file, '/distance', double(out.z(:)));
h5writeatt(file, '/', 'dims', 'time,distance');
h5writeatt(file, '/', 'data_units', 'm');
h5writeatt(file, '/', 'toolbox_version', char(dasim.version()));
info = struct('File', file, 'Dims', "time,distance", 'Size', [nt nc], 'SamplingRate', 1 / median(diff(t)), 'ChannelSpacing', median(diff(double(out.z(:)))), 'Version', dasim.version());
end
