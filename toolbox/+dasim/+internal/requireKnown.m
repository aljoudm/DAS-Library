function requireKnown(out, what, caller)
%DASIM.INTERNAL.REQUIREKNOWN  Clear error when a function needs a value that an imported recording does not have ("unknown").
%   what: "gauge" or "units" (units must be "m" for anything that needs metres).
if what == "gauge"
    g = "unknown";  if isfield(out, 'GaugeLength'), g = out.GaugeLength; elseif isfield(out, 'dev'), g = out.dev.GaugeLength; end
    if isstring(g) || ischar(g)
        error('dasim:importRecording:unknownGauge', '%s needs the gauge length of the recording, which is "unknown". Give GaugeLength=<metres> to dasim.importRecording.', caller);
    end
elseif what == "units"
    if isfield(out, 'Units') && out.Units ~= "m"
        u = out.Units;
        error('dasim:importRecording:unknownUnits', '%s needs elongation in metres; the recording is in "%s". Give Units="m" (or "nm") to dasim.importRecording only if the data really are elongation.', caller, u);
    end
end
end
