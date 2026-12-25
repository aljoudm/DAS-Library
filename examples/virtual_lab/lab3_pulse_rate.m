% LAB 3  Pulse rate. What is the longest fibre and the highest measurable vibration frequency for a given pulse rate?
addpath(fileparts(fileparts(fileparts(mfilename('fullpath')))));
d0 = dasim.device("generic");  c = d0.LightSpeed;  n = d0.GroupIndex;  rates = [250 500 1000 2000 4000];
Lmax = c ./ (2*n*rates);  Lfound = zeros(size(rates));                       % theory c/(2 n f) and the longest fibre dasim.device accepts
for k = 1:numel(rates)
    lo = 10;  hi = 2*Lmax(k);
    for it = 1:40, mid = (lo + hi)/2;  try, dasim.device("generic", FiberLength=mid, PulseRate=rates(k));  lo = mid;  catch, hi = mid;  end, end
    Lfound(k) = lo;
end
fp = [500 1000];  ratio = 0.2:0.2:1.4;  fapp = zeros(numel(fp), numel(ratio));  fth = fapp;
for j = 1:numel(fp)
    dev = dasim.device("generic", FiberLength=200, PulseRate=fp(j));
    for i = 1:numel(ratio)
        f0 = ratio(i) * fp(j)/2;  fth(j, i) = abs(f0 - fp(j) * round(f0 / fp(j)));       % alias of f0 at the pulse rate
        rec = dasim.simulate(dev, dasim.event("sine", Position=100, Frequency=f0, Amplitude=30e-9), Duration=1, Noise=false, Seed=1);
        out = dasim.process(rec);  [~, k] = max(sum(double(out.dL).^2, 2));  S = abs(fft(double(out.dL(k, :))));  S(1) = 0;  [~, m] = max(S(1:floor(end/2)));  fapp(j, i) = (m - 1) * out.fs / numel(out.t);
    end
end
f = figure('Visible', 'off', 'Position', [50 50 1200 480]);  tl = tiledlayout(f, 1, 2);
nexttile(tl);  loglog(rates, Lmax/1e3, 'k--', rates, Lfound/1e3, 'o');  xlabel('pulse rate [Hz]');  ylabel('longest fibre [km]');  title('c/(2 n f) (dashed) and what dasim.device accepts');  legend('theory', 'dasim.device', 'Location', 'southoutside');
nexttile(tl);  plot([0 fp(2)/2*1.4], [0 fp(2)/2*1.4], ':', 'Color', [.6 .6 .6]);  hold on;  c2 = lines(2);
for j = 1:2, plot(ratio * fp(j)/2, fth(j, :), '--', 'Color', c2(j, :));  plot(ratio * fp(j)/2, fapp(j, :), 'o', 'Color', c2(j, :));  end
xlabel('true frequency [Hz]');  ylabel('apparent frequency [Hz]');  title('aliasing (dashed: |f - k f_{pulse}|; dotted: no aliasing)');  legend('no aliasing', 'theory 500 Hz', 'sim 500 Hz', 'theory 1000 Hz', 'sim 1000 Hz', 'Location', 'southoutside');
exportgraphics(f, fullfile(fileparts(mfilename('fullpath')), 'figures', 'lab3_pulse_rate.png'), 'Resolution', 300);
fprintf('longest fibre: theory / dasim.device [m]:\n');  disp([Lmax; Lfound]);  fprintf('apparent frequency, theory - simulation [Hz] (rows 500, 1000 Hz):\n');  disp(fth - fapp);
% ANSWER: the longest fibre is c/(2 n f_pulse) (about 100 km at 1 kHz) and the highest measurable frequency is f_pulse/2.
%         Above it the line shows up at |f - k f_pulse|; exactly at f_pulse/2 a sine sampled at its zeros can vanish.
