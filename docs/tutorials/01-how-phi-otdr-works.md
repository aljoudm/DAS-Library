# Tutorial 1: how phase-sensitive OTDR works

**Class time:** about 45 minutes. **You need:** MATLAB and this toolbox on the path (`addpath("toolbox")` from the folder of the repository). Words in *italics* or unknown words: see the [glossary](../glossary.md). A `Seed` is a number that fixes the random noise: the same seed gives the same recording.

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
**How to read the figure.** Top panel: the horizontal axis is the position along the fibre [m], the vertical axis is time [s], and the colour is the size of the recovered elongation |dL| [nm] (blue is small, red is large). An event that stays at one place is a vertical stripe; each footstep of the walker is a short bright mark on it. The red triangle on the upper edge is the position that `detect` found. The white triangle on the lower edge is the true position (`Truth=rec.truth`); only a simulation knows it, a real recording has none. A moving event would also show a white dotted line, its true path. Bottom panel: vibration energy of each channel on a logarithmic axis; the red line is the detected position, and the dashed grey lines mark the part of the fibre that `detect` searches (the channels at both ends are left out).

## Step 3: the pulse rate limits what can be seen
The fibre is 500 m, so light needs about 5 microseconds for the round trip. The pulse must come back before the next one leaves, so the pulse rate has an upper limit; and a vibration of frequency f is only seen if the pulse rate is above 2f.
```matlab
for pr = [100 2000]
    d = dasim.device("generic", FiberLength=500, PulseRate=pr);
    o = dasim.process(dasim.simulate(d, dasim.event("sine", Position=200, Frequency=100), Duration=2, Seed=1));
    [~, c] = max(max(abs(o.dL), [], 2));                       % strongest channel
    x = double(o.dL(c, :));  X = abs(fft(x - mean(x)));  [~, k] = max(X(1:floor(end/2)));
    fprintf("pulse rate %4d Hz: the 100 Hz vibration appears at %.0f Hz\n", pr, (k-1) * o.fs / numel(x));
end
```
At a pulse rate of 100 Hz the 100 Hz vibration is not resolved (it appears at a wrong frequency or not at all); at 2000 Hz it appears at 100 Hz.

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
