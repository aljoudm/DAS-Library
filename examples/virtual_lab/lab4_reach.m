% LAB 4  Reach. How far along the fibre can a walking person be detected, for two attenuations?
addpath(fileparts(fileparts(fileparts(mfilename('fullpath')))));
atts = [0.2 1.0];  nRun = 20;  nd = 8;  dkm = zeros(2, nd);  sim = dkm;  thy = dkm;  snr0 = zeros(1, 2);
for a = 1:2
    dev0 = dasim.device("generic", FiberLength=400, Attenuation=atts(a));  snr0(a) = dev0.SNR;  d0 = snr0(a) / (2*atts(a));     % SNR(0) [dB] and the 0 dB distance [km]
    dkm(a, :) = linspace(0, 1.2*d0, nd);
    for j = 1:nd
        devTh = dasim.device("generic", FiberLength=400, Attenuation=atts(a), SNR=snr0(a) - 2*atts(a)*dkm(a, j));          % theory: same event at d = 0, noise raised by 2 a d
        for pass = 1:2
            if pass == 1, dev = dev0;  d = dkm(a, j) * 1e3;  else, dev = devTh;  d = 0;  end
            cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.02, NumRuns=49, StartDistance=d, SeedStart=100001);  ok = 0;
            for i = 1:nRun
                rec = dasim.simulate(dev, dasim.event("walking", Position=200, Coupling=3), StartDistance=d, Seed=5000 + 10*i);
                h = dasim.detect(dasim.process(rec), Threshold=cal.Threshold);  ok = ok + (h.detected && abs(h.position - 200) < 10);
            end
            if pass == 1, sim(a, j) = ok / nRun;  else, thy(a, j) = ok / nRun;  end
        end
    end
end
f = figure('Visible', 'off', 'Position', [50 50 1300 480]);  tl = tiledlayout(f, 1, 2);
for a = 1:2
    ax = nexttile(tl);  plot(ax, dkm(a, :), thy(a, :), 'k--s', dkm(a, :), sim(a, :), 'o-');  xline(ax, snr0(a)/(2*atts(a)), 'r:');  ylim(ax, [0 1.05]);
    xlabel(ax, 'distance of the window from the device [km]');  ylabel(ax, 'detection rate (20 runs)');  title(ax, sprintf('attenuation %.1f dB/km, SNR(0) = %.0f dB (red: SNR = 0 dB)', atts(a), snr0(a)));
    legend(ax, 'theory: d = 0, noise raised by 2 a d', 'simulation: StartDistance = d', 'Location', 'southoutside');
end
exportgraphics(f, fullfile(fileparts(mfilename('fullpath')), 'figures', 'lab4_reach.png'), 'Resolution', 300);
for a = 1:2, fprintf('a = %.1f dB/km, SNR(0) = %.1f dB\n  d [km]:  %s\n  theory:  %s\n  simul.:  %s\n', atts(a), snr0(a), num2str(dkm(a, :), '%6.1f'), num2str(thy(a, :), '%6.2f'), num2str(sim(a, :), '%6.2f')); end
% ANSWER: the detection rate depends on the distance only through the SNR, which falls by 2*attenuation dB per km; it equals the rate at d = 0 with that much more noise.
%         The detector loses half of the events at about 17 dB SNR, far before the 0 dB limit: about 45 km at 0.2 dB/km and 9 km at 1 dB/km for this event.
