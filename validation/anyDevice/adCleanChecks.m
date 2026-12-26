function R = adCleanChecks(R, s, dev, ev, dur, band) %#ok<INUSD>
%ADCLEANCHECKS  Noise-free checks: amplitude and frequency of a small known elongation, position of the drawn event(s), power against distance.
G = dev.GaugeLength;  Rz = dev.Resolution;  dz = dev.ChannelSpacing;  L = dev.NumChannels * dz;
seed = 5000 + 10 * s.ID;
Np = 2 * round(dur * dev.PulseRate / 2);  T = Np / dev.PulseRate;
nc = max(4, floor(0.1 * Np));  f = nc / T;
Geff = dev.GaugeSamples * dz;  Reff = dev.WindowSamples * dz;
extra = 100;  if Geff + Reff + extra * dz > L, extra = 20; end
W = Geff + Reff + extra * dz;                             % a section wider than gauge + pulse by 100 channel spacings (20 on a short fibre): in its middle part the strain is uniform over the whole gauge and the pulse, so the recovered elongation is strain x gauge = A * Geff / W (fading cannot change it)
A = 0.05 * (pi / dev.StrainPhaseFactor) * W / Geff;      % chosen so that the recovered elongation is 5 % of the largest one the phase can carry
p0 = L / 2;
if W <= L
    [r, ~] = adCallCatch(@() dasim.simulate(dev, dasim.event("sine", Position=p0, Width=W, Frequency=f, Amplitude=A), Duration=dur, Seed=seed + 3, Noise=false));
    if ~r.ok, R.Fail = strtrim(R.Fail + " clean sine: " + r.id + ": " + r.msg);  R.cAmp = 0; return, end
    rec = r.out;  out = dasim.process(rec);
    mid = find(abs(out.z - p0) <= 0.9 * (W - Geff - Reff) / 2);                            % middle part of the section
    X = fft(double(out.dL(mid, :)), [], 2);
    rr = 2 * abs(X(:, nc + 1)) / Np / (A * Geff / W);                                       % ratio per channel: fading makes single channels scatter, the middle value is unbiased
    neff = max(1, numel(mid) * min(1, dz / Reff));
    R.AmpRatio = median(rr);
    R.AmpTol = 4 * 1.25 * std(rr) / sqrt(neff) + 0.03;
    R.AmpLo = 1 - R.AmpTol;
    R.cAmp = double(abs(R.AmpRatio - 1) <= R.AmpTol);
    [~, ci] = max(max(abs(out.dL), [], 2));  Xc = abs(fft(double(out.dL(ci, :))));  [~, kmax] = max(Xc(2:floor(Np/2)));
    R.cFreqV1 = double(abs(kmax - nc) <= 1);
    Xs = sum(abs(X(:, 2:floor(Np/2))), 1);  [~, ksum] = max(Xs);                       % summed spectrum of the middle channels (a single fading channel may carry harmonics)
    R.cFreq = double(abs(ksum - nc) <= 1);
else
    rec = dasim.simulate(dev, [], Duration=dur, Seed=seed + 3, Noise=false);          % section does not fit on the fibre: amplitude and frequency not tested
end
% power against distance (round trip: 2 x attenuation)
z = rec.z(:);  idx = find(z >= Rz & z <= z(end));
if numel(idx) >= 50
    P = mean(abs(rec.field(idx, :)).^2, 2);
    y = 10 * log10(double(P));
    pf = polyfit(z(idx), y, 1);
    slope = pf(1) * 1000;  expct = -2 * dev.Attenuation;
    neff = numel(idx) * min(1, dz / Rz);
    se = 5.57 / (sqrt(neff) * std(z(idx))) * 1000;
    R.PowSlope = slope;  R.PowExp = expct;  R.PowSE = se;
    tol = 4 * se + 0.02 * abs(expct);
    R.cPowerV1 = double(abs(slope - expct) <= tol);
    pos = P > 0;  R.ZeroChannels = sum(~pos);                                       % a channel that receives no light at all cannot enter a logarithm
    pf = polyfit(z(idx(pos)), y(pos), 1);  slope = pf(1) * 1000;
    R.PowSlope = slope;
    R.cPower = double(abs(slope - expct) <= tol);
    R.PowInformative = double(tol <= 0.5 * abs(expct));
else
    R.PowInformative = 0;
end
clear rec out
% position of the drawn event(s), no noise
[r, ~] = adCallCatch(@() dasim.simulate(dev, ev, Duration=dur, Seed=seed + 4, Noise=false));
if ~r.ok, R.Fail = strtrim(R.Fail + " clean event: " + r.id + ": " + r.msg); R.cPos = 0; return, end
rec = r.out;  out = dasim.process(rec);
[rd, ~] = adCallCatch(@() dasim.detect(out, Band=[0.5 0.45 * dev.PulseRate]));
if ~rd.ok, R.Fail = strtrim(R.Fail + " clean detect: " + rd.id + ": " + rd.msg); R.cPos = 0; return, end
hit = rd.out;  tr = rec.truth;  best = Inf;  lim = NaN;
for i = 1:numel(tr)
    cp = dasim.comparePath(hit, tr(i));
    li = adPosLimit(dev, tr(i).Width, tr(i).Path, out.z);
    if cp.DistanceToPath / li < best, best = cp.DistanceToPath / li; R.PosErr = cp.DistanceToPath; lim = li; end
end
R.PosLim = lim;
R.EdgeZone = double(lim > max(G, Rz) + 0.5 * tr(1).Width + 2 * dz + 1e-9);
R.cPosV1 = double(R.PosErr <= lim);
zoneEnd = 8 * dz + (Geff + Reff) / 2;                                              % channels that detect leaves out, plus what the event spreads
pth = tr(1).Path(:);
if all(min(pth, L - pth) < zoneEnd) && numel(tr) == 1
    R.cPos = -1;                                                                   % the whole event is inside the channels that detect ignores: not applicable
else
    R.cPos = R.cPosV1;
end
end
