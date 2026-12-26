function rec2 = reproduce(rec)
%DASIM.REPRODUCE  Repeat a simulated recording from the information stored in it (device, events, all options, seed).
%
%   rec2 = dasim.reproduce(rec)
%
%   Inputs
%     rec   recording made by dasim.simulate (it stores rec.Version, rec.dev, rec.Events, rec.Options).
%   Outputs
%     rec2  the same recording made again; with the same toolbox version it is identical (rec2.field equals rec.field).
%
%   A warning is given if the toolbox version differs from the one that made the recording (a result may change between versions; see CHANGELOG.md).
%
%   Example
%     dev = dasim.device("generic", FiberLength=100, PulseRate=1000);
%     rec = dasim.simulate(dev, dasim.event("walking", Position=50), Duration=1, Seed=2);
%     rec2 = dasim.reproduce(rec);  isequal(rec.field, rec2.field)
%
%   LIMITS. Only recordings made with this function's version or later that store Options; the result is identical only with the same toolbox version and the same MATLAB random-number generator.
%
%   See also dasim.simulate, dasim.version.
arguments
    rec (1,1) struct
end
need = {'Version', 'dev', 'Events', 'Options'};
if ~all(isfield(rec, need))
    error('dasim:reproduce:notStored', 'This recording does not store %s. Only recordings made by dasim.simulate of version %s or later can be repeated.', strjoin(need(~isfield(rec, need)), ', '), dasim.version());
end
if string(rec.Version) ~= dasim.version()
    warning('dasim:reproduce:otherVersion', 'The recording was made by toolbox version %s, this is version %s: the result may differ (see CHANGELOG.md).', rec.Version, dasim.version());
end
nv = namedargs2cell(rec.Options);
rec2 = dasim.simulate(rec.dev, rec.Events, nv{:});
end
