# Tutorial 1: how phase-sensitive OTDR works

**Class time:** about 45 minutes. **You need:** MATLAB and this toolbox on the path (`addpath("toolbox")`).

## Idea in five sentences
An interrogator sends short light pulses into a fibre. Each stretch of fibre scatters a little light back, and the light from one stretch of fibre adds up to a pattern that depends on the exact positions of the scatterers. When the ground shakes, the fibre stretches by a tiny length, the pattern changes, and the phase of the returning light shifts. The time at which the light comes back tells where it was scattered (round trip at the speed of light in glass), so one pulse gives one sample for every channel along the fibre. Repeating the pulse (the pulse rate) turns the samples into a recording: time against position.

## Step 1: one recording
```matlab
dev = dasim.device("generic", FiberLength=500, PulseRate=2000);
ev  = dasim.event("walking", Position=200);
rec = dasim.simulate(dev, ev, Duration=2, Seed=1);
out = dasim.process(rec);                      % elongation per channel and time sample
size(out.dL)                                    % channels x time samples
out.fs                                          % sampling rate in Hz: the pulse rate
```
`out.dL` is the change of the fibre length [m] over one gauge length at each channel and time. A walking person leaves a series of short impacts at one position.

## Step 2: find the event
```matlab
hit = dasim.detect(out);
fprintf("detected at %.1f m, true position 200 m, score %.1f\n", hit.position, hit.score);
dasim.plotWaterfall(out, hit, Truth=rec.truth);
```

## Step 3: the pulse rate limits what can be seen
The fibre is 500 m, so light needs about 5 microseconds for the round trip. The pulse must come back before the next one leaves, so the pulse rate has an upper limit; and a vibration of frequency f is only seen if the pulse rate is above 2f.
```matlab
slow = dasim.device("generic", FiberLength=500, PulseRate=100);
r2 = dasim.process(dasim.simulate(slow, dasim.event("sine", Position=200, Frequency=100), Duration=2, Seed=1));
```
A 100 Hz vibration sampled at 100 Hz is not resolved; compare with `PulseRate=2000`.

## Exercise 1
Simulate the same walking event at `Seed = 1, 11, 21`. Does the detected position change? Report the three positions and their spread.

## Exercise 2
Simulate a "digging" event at 200 m with `Noise=false`, then with `Noise=true`. Compare `max(abs(out.dL(:)))` of the two recordings. What does the difference tell you about the noise?

## Solutions
Exercise 1: the three positions lie within a few metres of 200 m, the spread being about the channel spacing; the seed changes the noise and the footstep times, not the place.
```matlab
p = zeros(1, 3);
for k = 1:3
    r = dasim.simulate(dev, ev, Duration=2, Seed=1 + 10*(k-1));
    p(k) = dasim.detect(dasim.process(r)).position;
end
disp(p)
```
Exercise 2: without noise the maximum is the signal alone; with noise it is larger or equal, and for a weak event the noise decides what the detector sees.
```matlab
d = dasim.event("digging", Position=200);
a = dasim.process(dasim.simulate(dev, d, Duration=2, Seed=1, Noise=false));
b = dasim.process(dasim.simulate(dev, d, Duration=2, Seed=1, Noise=true));
[max(abs(a.dL(:))) max(abs(b.dL(:)))]
```
