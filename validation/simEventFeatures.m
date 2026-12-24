function [R, ex] = simEventFeatures(type, dev, N, opts)
%SIMEVENTFEATURES  The same features for simulated events (N windows, natural variation on, ranges of dasim.internal.eventParams).
%   [R, ex] = simEventFeatures("walking", dev, 40, Duration=8, Seed=100)
%   The event sits in the middle of the fibre (its position at mid-recording). Moving=false: it stays there (version 0.1 behaviour,
%   which the earlier caches hold). Moving=true: Speed drawn from dasim.internal.speedRange, random Direction; the channel is then searched
%   along the whole path on the fibre. Params overrides ranges, e.g. Ranges=struct('SpectralSlope',[1 3]). Signal: channel with the largest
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
    opts.Moving (1,1) logical = false
    opts.Ranges = struct()
    opts.Width = []
end
fs = 500;  dec = round(dev.PulseRate / fs);
P = dasim.internal.eventParams(type);
s = RandStream('mt19937ar', 'Seed', opts.Seed);
rows = cell(N, 1);
for i = 1:N
    prm = P.Default;
    if opts.UseRanges
        for pn = P.Names
            r = P.Range.(pn);
            if isfield(opts.Ranges, pn), r = opts.Ranges.(pn); end
            prm.(pn) = r(1) + diff(r) * rand(s);
        end
    end
    spd = 0;  dirn = 1;
    if opts.Moving
        sr = dasim.internal.speedRange(type);  spd = sr(1) + diff(sr) * rand(s);  dirn = 2 * (rand(s) > 0.5) - 1;
    end
    args = {};  if ~isempty(opts.Width), args = {'Width', opts.Width}; end      % (comma-separated name, value pairs)
    ev = dasim.event(type, 'Position', dev.FiberLength/2, 'Params', prm, 'Speed', spd, 'Direction', dirn, args{:});
    rec = dasim.simulate(dev, ev, Duration=opts.Duration, Seed=opts.Seed + 10*i);
    out = dasim.process(rec);
    X = dasim.internal.decimateFft(out.dL, out.fs, dec, 2);
    Xb = dasim.internal.bandpass(double(X), fs, [8 200], 2);
    E = mean(Xb.^2, 2);
    ok = 9:(numel(E) - 8);
    half = max(15, spd * opts.Duration / 2 + 5);                  % the path is known: search along it (15 m around a source that stays)
    near = ok(abs(out.z(ok) - dev.FiberLength/2) <= half);
m5 = movmean(E, 5);  [~, k] = max(m5(near));  k = near(k);
    F = signalFeatures(Xb(k, :), fs, opts.WantBursts);
    F.width = spatialWidth(Xb, fs, k, dev.ChannelSpacing);
    F.params = prm;  F.speed = spd;
    rows{i} = F;
    if i == 1
        ex.Xb = Xb;  ex.t = (0:size(Xb, 2)-1) / fs;  ex.z = out.z;  ex.k = k;  ex.fs = fs;  ex.spacing = dev.ChannelSpacing;
    end
end
R = rows;
end
