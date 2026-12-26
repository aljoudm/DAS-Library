# Tutorial 2: pulse length, gauge length and distance

**Class time:** about 45 minutes.

## Idea
The pulse width sets how short a stretch of fibre one sample comes from (resolution = c * width / (2 n)). The gauge length is the length over which the instrument measures the stretch: a vibration that is shorter than the gauge length is averaged out. The distance matters because the light is attenuated: far along the fibre the signal-to-noise ratio is lower.

## Step 1: gauge length against event width
```matlab
ev = dasim.event("sine", Position=250, Width=5, Frequency=50);
for G = [5 10 20]
    dev = dasim.device("generic", FiberLength=500, PulseRate=2000, GaugeLength=G);
    out = dasim.process(dasim.simulate(dev, ev, Duration=1, Seed=1, Noise=false));
    fprintf("gauge %2d m: peak elongation %.2e m\n", G, max(abs(out.dL(:))));
end
```
For a gauge shorter than the event, the peak is about the event's own elongation; for a longer gauge the same elongation is spread over more fibre and the peak falls.

## Step 2: distance
```matlab
dev = dasim.device("generic", FiberLength=2000, PulseRate=2000);
for z = [200 1000 1800]
    out = dasim.process(dasim.simulate(dev, dasim.event("walking", Position=z), Duration=2, Seed=1));
    h = dasim.detect(out);
    fprintf("event at %4d m: score %.1f\n", z, h.score);
end
```
The score of the same event falls with distance because the light that comes back from far away is weaker.

## Exercise 1
Find the gauge length that gives the largest peak for a 3 m wide event (try 2, 3, 5, 10 m). Explain the result with the text in Step 1.

## Exercise 2
At which distance does the walking event in Step 2 stop being found at the threshold `3`? Use steps of 200 m, one seed.

## Solutions
Exercise 1: with `Width=3`, the gauge lengths 2 and 3 m give the largest peaks, because they are not longer than the event; larger gauge lengths average it out.
```matlab
ev3 = dasim.event("sine", Position=250, Width=3, Frequency=50);
for G = [2 3 5 10]
    d = dasim.device("generic", FiberLength=500, PulseRate=2000, GaugeLength=G);
    o = dasim.process(dasim.simulate(d, ev3, Duration=1, Seed=1, Noise=false));
    fprintf("gauge %2d m: %.2e m\n", G, max(abs(o.dL(:))));
end
```
Exercise 2: the answer depends on the device settings and the seed; the loop below prints it for this device. Compare it with `dasim.calibrateThreshold`, which gives a threshold for a stated false-alarm rate instead of the value 3.
```matlab
for z = 200:200:1800
    o = dasim.process(dasim.simulate(dev, dasim.event("walking", Position=z), Duration=2, Seed=1));
    h = dasim.detect(o, Threshold=3);
    fprintf("%4d m: found %d\n", z, ~isempty(h) && h.score >= 3);
end
```
