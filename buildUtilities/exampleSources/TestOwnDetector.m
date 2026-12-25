%% Test your own detector
% One question: how good is my detector compared with a built-in one, on recordings with known events? dasim.evaluate takes any function handle, the recordings and the
% labels, and returns the detection rate at a fixed false-alarm rate, the position error, the chance level and intervals.

%% Make recordings with known events (a third has an event, the rest are quiet)
dev = dasim.device("generic", FiberLength=120, PulseRate=1000, GaugeLength=10, Resolution=10, ChannelSpacing=2, PeakPower=0.1);
n = 60;  recs = cell(1, n);  labels = cell(1, n);
for i = 1:n
    if mod(i, 3) == 0, ev = dasim.event("walking", Position=15 + 1.5*i);  else, ev = []; end
    rec = dasim.simulate(dev, ev, Duration=2, Seed=10*i);
    recs{i} = dasim.process(rec);
    if ~isempty(ev), labels{i} = rec.truth(1); end            % [] means: quiet recording
end

%% Your detector: any function that returns a score and a position
myDetector = @(out) struct("score", max(movmean(mean(double(out.dL).^2, 2), 5)) / median(mean(double(out.dL).^2, 2)), ...
                           "position", out.z(find(movmean(mean(double(out.dL).^2, 2), 5) == max(movmean(mean(double(out.dL).^2, 2), 5)), 1)));

%% Compare it with the built-in detector
mine    = dasim.evaluate(myDetector, recs, labels);
builtin = dasim.evaluate("mean", recs, labels);
fprintf("found (detected and within 10 m): mine %.2f, built-in %.2f, chance %.2f\n", mine.FoundRate(1), builtin.FoundRate(1), builtin.ChanceLevel);
