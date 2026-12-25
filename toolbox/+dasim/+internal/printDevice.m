function printDevice(dev, prof)
%PRINTDEVICE  Print name | value | unit | tag for every field of a device (used when Verbose=true).
fprintf('\nDevice profile "%s"\n', dev.Profile);
fprintf('%-26s %14s  %-6s  %s\n', 'field', 'value', 'unit', 'source');
keys = dasim.internal.profileKeys();
for i = 1:numel(keys)
    k = keys{i};
    x = dev.(k);
    unit = "";
    if isfield(prof.unit, k), unit = prof.unit.(k); end
    if ischar(x) || isstring(x)
        fprintf('%-26s %14s  %-6s  %s\n', k, x, unit, dev.Source.(k));
    else
        fprintf('%-26s %14.6g  %-6s  %s\n', k, x, unit, dev.Source.(k));
    end
end
fprintf('%-26s %14.6g  %-6s  %s\n', 'PulseRateMax', dev.PulseRateMax, 'Hz', dev.Source.PulseRateMax);
fprintf('%-26s %14d  %-6s  %s\n', 'NumChannels', dev.NumChannels, '-', dev.Source.NumChannels);
fprintf('\n');
end
