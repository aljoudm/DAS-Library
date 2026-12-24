function [R, ex] = simEventFeatures(type, dev, N, opts)
%SIMEVENTFEATURES  The same features for simulated events (N windows, natural variation on, ranges of dasim.internal.eventParams).
%   [R, ex] = simEventFeatures("walking", dev, 40, Duration=8, Seed=100)
%   The event sits in the middle of the fibre and stays there (events do not move in version 0.1). Signal: channel with the largest
%   energy within 15 m of the event (the position is known, as the curve is for the real events), 4 -> 500 Hz by the same FFT low-pass as the real data. R: table with one row per window.
%   ex: the first window, for figures (Xb, t, z, k).
arguments
    type (1,1) string
    dev (1,1) struct
    N (1,1) double
    opts.Duration (1,1) double = 8
    opts.Seed (1,1) double = 100
    opts.WantBursts (1,1) logical = true
    opts.UseRanges (1,1) logical = true
end
fs = 500;  dec = round(dev.PulseRate / fs);
P = dasim.internal.eventParams(type);
s = RandStream('mt19937ar', 'Seed', opts.Seed);
rows = cell(N, 1);
for i = 1:N
    prm = P.Default;
    if opts.UseRanges
        for pn = P.Names
            r = P.Range.(pn);  prm.(pn) = r(1) + diff(r) * rand(s);
        end
    end
    ev = dasim.event(type, Position=dev.FiberLength/2, Params=prm);
    rec = dasim.simulate(dev, ev, Duration=opts.Duration, Seed=opts.Seed + 10*i);
    out = dasim.process(rec);
    X = dasim.internal.decimateFft(out.dL, out.fs, dec, 2);
    Xb = dasim.internal.bandpass(double(X), fs, [8 200], 2);
    E = mean(Xb.^2, 2);
    ok = 9:(numel(E) - 8);
    near = ok(abs(out.z(ok) - dev.FiberLength/2) <= 15);          % the event position is known: search within 15 m of it
m5 = movmean(E, 5);  [~, k] = max(m5(near));  k = near(k);
    F = signalFeatures(Xb(k, :), fs, opts.WantBursts);
    F.width = spatialWidth(Xb, fs, k, dev.ChannelSpacing);
    F.params = prm;
    rows{i} = F;
    if i == 1
        ex.Xb = Xb;  ex.t = (0:size(Xb, 2)-1) / fs;  ex.z = out.z;  ex.k = k;  ex.fs = fs;  ex.spacing = dev.ChannelSpacing;
    end
end
R = rows;
end
