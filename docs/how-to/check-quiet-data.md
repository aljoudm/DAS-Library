# How to check that quiet data are quiet

**Why.** A threshold, a baseline or a noise model learns what "normal" looks like from the recordings you give it. If those contain a car, a loud channel or a footstep that nobody noticed, the threshold comes out too high (real events are missed) or the reported false-alarm rate is wrong, and no number shows it. The check finds such problems before they enter.

Before you make a threshold, a baseline or a noise model from recordings that you believe are quiet, run `dasim.checkQuiet`. It warns about loud channels, activity that repeats elsewhere on a cable that returns along its own route, and edge effects.

```matlab
dev = dasim.device("generic", FiberLength=200, PulseRate=1000);
q = {dasim.process(dasim.simulate(dev, [], Duration=1, Seed=1)), dasim.process(dasim.simulate(dev, [], Duration=1, Seed=11)), dasim.process(dasim.simulate(dev, [], Duration=1, Seed=21))};
res = dasim.checkQuiet(q, Warn=false);
disp(res.Problems)
```
