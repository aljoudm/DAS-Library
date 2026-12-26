# How to test your own detector

A detector is any function that takes a recording and returns a struct with `score` (larger means more likely an event) and `position` [m]. `dasim.evaluate` runs it the same way as the built-in detectors.

```matlab
dev = dasim.device("generic", FiberLength=120, PulseRate=1000, GaugeLength=10, Resolution=10, ChannelSpacing=2, PeakPower=0.1);
n = 40;  recs = cell(1, n);  labels = cell(1, n);
for i = 1:n
    if mod(i, 2) == 0, ev = dasim.event("walking", Position=15 + 2*i); else, ev = []; end
    rec = dasim.simulate(dev, ev, Duration=2, Seed=10*i);
    recs{i} = dasim.process(rec);  if ~isempty(ev), labels{i} = rec.truth(1); end
end
myDetector = @(out) struct("score", max(mean(double(out.dL).^2, 2)), "position", out.z(find(mean(double(out.dL).^2, 2) == max(mean(double(out.dL).^2, 2)), 1)));
res = dasim.evaluate(myDetector, recs, labels);
disp(res.FoundRate)
```
Recorded data: use `dasim.importRecording` for the recordings, and give `labels` as the position or path of each known event. Read the tutorial "Testing a detector fairly" first.
