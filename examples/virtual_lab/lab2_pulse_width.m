% LAB 2  Pulse width. How do resolution R and signal-to-noise ratio trade, and what does it do to detection (the ex03 lesson: R = 2 m, Coupling 1)?
addpath(fileparts(fileparts(fileparts(mfilename('fullpath')))));
Rs = [2 4 8 16 32];  nRun = 20;  [snr, fwhm, rate, lo, hi] = deal(zeros(size(Rs)));
for k = 1:numel(Rs)
    dev = dasim.device("generic", FiberLength=400, Resolution=Rs(k));
    r0 = dasim.simulate(dev, [], Duration=0.01, Noise=false, Seed=1);  r1 = dasim.simulate(dev, [], Duration=0.01, Seed=1);
    snr(k) = 10*log10(mean(abs(r0.field(1:30, :)).^2, 'all') / mean(abs(r1.field(1:30, :) - r0.field(1:30, :)).^2, 'all'));     % measured SNR at the fibre start
    one = dasim.simulate(dev, dasim.event("sine", Position=200, Width=1, Amplitude=30e-9), Duration=0.2, Noise=false, Seed=1);
    a = sqrt(mean(double(dasim.process(one).dL).^2, 2));  fwhm(k) = sum(a >= max(a)/2) * dev.ChannelSpacing;                    % width of the response of a 1 m event
    cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.02, NumRuns=49, SeedStart=100001);  ok = 0;
    for i = 1:nRun
        rec = dasim.simulate(dev, dasim.event("walking", Position=200, Coupling=1), Seed=5000 + 10*i);
        h = dasim.detect(dasim.process(rec), Threshold=cal.Threshold);  ok = ok + (h.detected && abs(h.position - 200) < 10);
    end
    p = ok / nRun;  z = 1.96;  rate(k) = p;  lo(k) = (p + z^2/(2*nRun) - z*sqrt(p*(1-p)/nRun + z^2/(4*nRun^2))) / (1 + z^2/nRun);  hi(k) = (p + z^2/(2*nRun) + z*sqrt(p*(1-p)/nRun + z^2/(4*nRun^2))) / (1 + z^2/nRun);
end
f = figure('Visible', 'off', 'Position', [50 50 1500 480]);  tl = tiledlayout(f, 1, 3);
nexttile(tl);  semilogx(Rs, snr(1) + 20*log10(Rs/Rs(1)), 'k--', Rs, snr, 'o-');  xlabel('resolution R [m]');  ylabel('SNR at the fibre start [dB]');  title('SNR: theory +20 log10(R) from the first point');  legend('theory (R^2)', 'simulation', 'Location', 'southoutside');
nexttile(tl);  semilogx(Rs, max(20, Rs), 'k--', Rs, fwhm, 'o-');  xlabel('resolution R [m]');  ylabel('FWHM of a 1 m event [m]');  title('width (gauge 20 m): theory max(G, R)');  legend('theory', 'simulation', 'Location', 'southoutside');
nexttile(tl);  errorbar(Rs, rate, rate - lo, hi - rate, 'o-');  set(gca, 'XScale', 'log');  ylim([0 1.05]);  xlabel('resolution R [m]');  ylabel('walking, Coupling 1: detected and within 10 m');  title('detection rate (20 runs, 95 % Wilson), FAR target 2 %');
exportgraphics(f, fullfile(fileparts(mfilename('fullpath')), 'figures', 'lab2_pulse_width.png'), 'Resolution', 300);
fprintf('R      SNR theory   SNR sim   FWHM theory   FWHM sim   detection\n');  fprintf('%-6g %-12.1f %-9.1f %-13g %-10g %.2f [%.2f %.2f]\n', [Rs; snr(1) + 20*log10(Rs/Rs(1)); snr; max(20, Rs); fwhm; rate; lo; hi]);
% ANSWER: SNR grows as R^2 (6 dB per doubling of the pulse), the width as max(gauge, R) plus a smear; the default detector needs about 30 dB to find a Coupling 1 walker (R >= 8 m here).
%         A short pulse buys resolution and costs detectability (the ex03 lesson: R = 2 m, 0 of 20 found).
