# Tutorial 3: testing a detector fairly

**Class time:** 60 minutes.

## Idea
A detector has two errors: it can miss an event, and it can raise an alarm when there is none. Both numbers are needed, and both need an interval, because a rate from 20 runs is not a rate from 2000 runs. The threshold must be chosen from quiet data only, at a stated false-alarm rate, before looking at events. Then the detector is run once on data that were not used to choose anything.

## Step 1: a threshold from quiet data
**Why quiet data first.** The threshold says how large a score must be before an alarm is raised, and it is set so that quiet recordings raise an alarm only at the false-alarm rate you accept. If the "quiet" recordings contain a passing car, a loud channel or an unnoticed footstep, the threshold comes out too high and real events are missed, or the false-alarm rate you report is wrong, and nothing in the numbers shows it. So check the quiet data first: see [how to check that quiet data are quiet](../how-to/check-quiet-data.md) (`dasim.checkQuiet`). Simulated quiet data, as below, need no check.
```matlab
dev = dasim.device("generic", FiberLength=500, PulseRate=1000);
cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.05, NumRuns=60, Duration=1, Seed=1000);
fprintf("threshold %.2f (false-alarm rate %.2f, %d quiet runs)\n", cal.Threshold, cal.FalseAlarmRate, cal.NumRuns);
```

## Step 2: detection rate with an interval
```matlab
n = 20;  found = 0;
for k = 1:n
    p = 100 + 15*k;
    o = dasim.process(dasim.simulate(dev, dasim.event("running", Position=p, Coupling=2), Duration=1, Seed=2000 + 10*k));
    h = dasim.detect(o, Threshold=cal.Threshold);
    found = found + (~isempty(h) && abs(h.position - p) <= 10);
end
z = 1.96;  ph = found/n;
w = z*sqrt(ph*(1-ph)/n + z^2/(4*n^2)) / (1 + z^2/n);
c = (ph + z^2/(2*n)) / (1 + z^2/n);
fprintf("found %d of %d: %.2f, 95%% interval %.2f to %.2f (Wilson)\n", found, n, ph, c - w, c + w);
```
The seeds are spaced by 10, so that no two runs share a random stream.

## Step 3: the lesson of "quiet" data
In the public Brno recordings, stretches that were meant to be quiet contained activity somewhere along the cable in several recordings. A threshold set from them was too high, and the detector missed events that it would have found. The toolbox has `dasim.checkQuiet` for this check; see the how-to page "Check that quiet data are quiet".
```matlab
q = dasim.process(dasim.simulate(dev, [], Duration=1, Seed=7));
disp(dasim.checkQuiet(q))
```

## Exercise 1
Repeat Step 2 with `FalseAlarmRate=0.01` (use `NumRuns=300`). How do the threshold and the detection rate change?

## Exercise 2
A colleague reports 100 % detection on 5 events. Compute the Wilson interval for 5 of 5 and say what can be claimed.

## Solutions
Exercise 1: a lower false-alarm rate gives a higher threshold and a lower detection rate; the price of fewer false alarms is more missed events. Run the same code with the new value.
```matlab
cal1 = dasim.calibrateThreshold(dev, FalseAlarmRate=0.01, NumRuns=300, Duration=1, Seed=5000);
disp([cal.Threshold cal1.Threshold])
```
Exercise 2: for 5 of 5 the interval is about 0.57 to 1.00, so the data say only that the rate is probably above 0.57.
```matlab
n = 5;  ph = 1;  z = 1.96;
c = (ph + z^2/(2*n)) / (1 + z^2/n);  w = z*sqrt(ph*(1-ph)/n + z^2/(4*n^2)) / (1 + z^2/n);
disp([c - w, min(1, c + w)])
```
