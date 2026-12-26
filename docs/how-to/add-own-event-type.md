# How to add your own event type (without changing the toolbox)

Use the `custom` event: give it a waveform, either a vector of elongations [m], one value per pulse, or a function of time in seconds.

```matlab
dev = dasim.device("generic", FiberLength=300, PulseRate=1000);
ev = dasim.event("custom", Position=150, Width=5, Waveform=@(t) 50e-9 * sin(2*pi*40*t) .* (t > 0.5));
rec = dasim.simulate(dev, ev, Duration=2, Seed=1);
hit = dasim.detect(dasim.process(rec));
```
The event can move: add `Speed` (m/s) to the `dasim.event` call for the types that allow it (see `help dasim.event`). To keep it for later, write a small function of your own that returns `dasim.event("custom", ...)` and put it in your own folder.
