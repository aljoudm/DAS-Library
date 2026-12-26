function R = adSnrChecks(R, s, dev)
%ADSNRCHECKS  Noise power, SNR level, and SNR against peak power and pulse width (a few pulses, all channels).
seed = 5000 + 10 * s.ID;
m0 = adSnr(dev, seed);
if ~isfinite(m0.snr), return, end
R.SnrMeas = m0.snr;  R.SnrExp = m0.exp;
R.NoisePowRatio = m0.noise / dev.NoisePower;
R.cNoisePow = double(abs(R.NoisePowRatio - 1) <= 4 / sqrt(m0.K * m0.Np));
R.cSnrLevel = double(abs(m0.snr - m0.exp) <= 4.34 * 4 / sqrt(m0.Keff) + 0.1);
given = ~isnan(s.SNR);
[rp, ~] = adCallCatch(@() adMakeDev(s, 2, 1));
if rp.ok
    mP = adSnr(rp.out, seed);
    if isfinite(mP.snr)
    R.SnrPDelta = mP.snr - m0.snr;  expP = 10 * log10(2);  if given, expP = 0; end
    R.cSnrP = double(abs(R.SnrPDelta - expP) <= 4.34 * 4 * sqrt(2 / (m0.K * m0.Np)) + 0.1);
    end
end
[rw, ~] = adCallCatch(@() adMakeDev(s, 1, 2));
if rw.ok
    mW = adSnr(rw.out, seed);
    R.SnrWDelta = mW.snr - m0.snr;  expW = 20 * log10(2);  if given, expW = 0; end
    if isfinite(mW.snr)
        R.cSnrW = double(abs(R.SnrWDelta - expW) <= 4.34 * 4 * sqrt(2 / min(m0.Keff, mW.Keff)) + 0.1);
    end
end
end

function m = adSnr(d, seed)
% measured SNR from a noise-free and a noisy recording with the same seed (the difference is the noise)
m = struct('snr', NaN, 'exp', NaN, 'noise', NaN, 'K', 0, 'Np', 0, 'Keff', 1);
Nw = d.WindowSamples;
K = min(300, d.NumChannels - Nw);
if K < 20, return, end
dur = 40 / d.PulseRate;
Ec = dasim.simulate(d, [], Duration=dur, Seed=seed, Noise=false);
En = dasim.simulate(d, [], Duration=dur, Seed=seed, Noise=true);
idx = Nw + (1:K);
c = Ec.field(idx, :);  n = En.field(idx, :) - c;
Pc = mean(abs(c).^2, 'all');  Pn = mean(abs(n).^2, 'all');
m.snr = 10 * log10(double(Pc / Pn));  m.noise = double(Pn);
zbar = mean(Ec.z(idx));
m.exp = d.SNR - 2 * d.Attenuation * zbar / 1000;
m.K = K;  m.Np = size(c, 2);  m.Keff = max(1, K * min(1, d.ChannelSpacing / d.Resolution));
end
