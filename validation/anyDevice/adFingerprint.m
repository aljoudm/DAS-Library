function T = adFingerprint(resultCsv)
%ADFINGERPRINT  SHA-256 of the numbers of 30 fixed calls (three devices x events x noise on/off, process, detect, alarms, calibrate, data set, DASCore export).
%   Run before and after a correction: the two tables must be identical (published results do not change). Warnings are not part of the fingerprint.
devs = {dasim.device("generic", FiberLength=300, PulseRate=1000, GaugeLength=10, Resolution=10, ChannelSpacing=2), ...
        dasim.device("generic", FiberLength=1000, PulseRate=2000), ...
        dasim.device("generic", FiberLength=2000, PulseRate=1000, GaugeLength=40, Resolution=20, ChannelSpacing=4)};
types = ["walking" "digging" "vehicle" "running"];
rows = {};
gs = warning('off', 'all');  restoreW = onCleanup(@() warning(gs));
for d = 1:3
    dev = devs{d};  L = dev.NumChannels * dev.ChannelSpacing;
    for k = 1:numel(types)
        for noise = [true false]
            if k > 2 && ~noise, continue, end
            sp = 0;  if types(k) == "vehicle" || types(k) == "running", sp = 4; end
            ev = dasim.event(types(k), Position=0.4 * L, Speed=sp);
            rec = dasim.simulate(dev, ev, Duration=1, Seed=100 * d + 10 * k, Noise=noise);
            out = dasim.process(rec);
            hit = dasim.detect(out);
            h = dasim.detect(out, BlockSeconds=0.5, Alarms=true);
            name = sprintf("dev%d %s noise=%d", d, types(k), noise);
            rows(end+1, :) = {name, hashOf({rec.field, out.dL, hit.position, hit.score, hit.E, [h.position], [h.score]})}; %#ok<AGROW>
        end
    end
    cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.1, NumRuns=9, Duration=0.5, SeedStart=7000 + 100 * d);
    rows(end+1, :) = {sprintf("dev%d calibrate", d), hashOf({cal.Threshold, cal.Scores})}; %#ok<AGROW>
    f = fullfile(tempname, "d.h5");
    dasim.makeDataset(dev, f, WindowsPerClass=3, Duration=0.5, Seed=50 + d, Margin=min(40, 0.2 * L), Classes=["walking" "rest"]);
    D = dasim.readDataset(f);
    rows(end+1, :) = {sprintf("dev%d dataset", d), hashOf({D.dL, D.z, D.t})}; %#ok<AGROW>
    rec = dasim.simulate(dev, dasim.event("sine", Position=0.5 * L), Duration=0.5, Seed=9);
    o = dasim.process(rec);
    rows(end+1, :) = {sprintf("dev%d sine + moving", d), hashOf({o.dL, dasim.process(dasim.simulate(dev, dasim.event("walking", Position=0.5 * L, Speed=2, Direction=-1), Duration=0.5, Seed=19)).dL})}; %#ok<AGROW>
    tdir = tempname;  mkdir(tdir);  f2 = fullfile(tdir, "e.h5");  dasim.exportDASCore(o, f2);
    rows(end+1, :) = {sprintf("dev%d dascore", d), hashOf({h5read(f2, '/data'), h5read(f2, '/time'), h5read(f2, '/distance')})}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'Call', 'SHA256'});
if nargin > 0, writetable(T, resultCsv); end
end

function h = hashOf(c)
md = java.security.MessageDigest.getInstance('SHA-256');
for i = 1:numel(c)
    x = c{i};
    if isempty(x), continue, end
    if isstruct(x), x = struct2cell(x); x = [x{:}]; end
    md.update(typecast(double(x(:)), 'uint8'));
end
b = typecast(md.digest(), 'uint8');
h = string(lower(reshape(dec2hex(b).', 1, [])));
end
