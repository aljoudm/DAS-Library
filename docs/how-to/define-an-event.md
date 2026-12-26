# How to describe an event: Position, Width and Coupling

`dasim.event` only describes an event; `dasim.simulate` makes its waveform. Three settings decide where the event is, how long a stretch of fibre it moves, and how strong it is.

```matlab
dev = dasim.device("generic", FiberLength=500, PulseRate=2000);
ev  = dasim.event("sine", Position=250, Width=10, Coupling=1, Frequency=100, Amplitude=30e-9);
rec = dasim.simulate(dev, ev, Duration=1, Seed=1, Noise=false);
out = dasim.process(rec);
disp(max(abs(out.dL), [], "all") * 1e9)      % peak elongation in nm, about 30 here
```

| Setting | Meaning | Unit | Sensible range | What changes in the waterfall figure | Assumed? |
|---|---|---|---|---|---|
| `Position` | centre of the stretched section, measured from the start of the recording window | m | inside the fibre, at least one gauge length from both ends (an event nearer the end is cut off and is harder to find) | the bright stripe and the true-position marker move along the horizontal axis; nothing else changes | no: you choose it |
| `Width` | length of the stretched section of fibre | m | about 1 m to 50 m; the default depends on the type (3 m digging, 5 m walking, 30 m old vehicle, 50 m background) | a wider section gives a wider stripe; a width much longer than the gauge length lowers the peak (measured: 20 nm instead of 30 nm at Width=30 with a 20 m gauge length) | yes: the default widths are model assumptions, not measurements |
| `Coupling` | amplitude factor between the event and the fibre; 1 = the amplitude of the model | none | 0.1 to 10 | the colour of the stripe gets brighter in proportion (measured peak 15, 30, 60 nm at 0.5, 1, 2); the stripe width and position stay | yes: how strongly a real cable feels a footstep depends on the ground and the cable, and is not known to this toolbox |

Measured on the device above (gauge length 20 m, channel spacing 2 m, no noise): the stripe is about 20 to 28 m wide at half of the peak whatever `Width` is, because the gauge length smooths it; the detected position of an event at 250 m lay at 253 m (3 m off, one channel spacing and a half), so positions are good to about the gauge length, not better.

Two more settings that matter: `Speed` (m/s, 0 = the event stays) and `Direction` (+1 or -1); see `help dasim.event`.
