# DAS Simulation Toolbox

MATLAB toolbox (namespace `dasim`, base MATLAB only) that simulates phase-sensitive OTDR (distributed acoustic sensing, DAS) recordings of intrusion events, reads recordings made by an interrogator, finds events, and tests detectors.

The toolbox does not control or replace an interrogator: it simulates one, and it reads recordings that an interrogator has made.

![A simulated walking person on a 1 km fibre](images/first_event.png)

*Top: position along the fibre [m] against time [s]; colour is the recovered elongation |dL| (blue small, red large). Red triangle (top edge): detected position. White triangle (bottom edge): true position, known only in a simulation. Bottom: energy per channel.*

**For whom.** Students and researchers who want to see how pulse length, gauge length and distance shape a DAS recording, build labelled data sets, or test a detector fairly.
**What it does not do.** It is not a processing package for recorded data (see [Which tool should I use?](docs/explanations/which-tool.md)), does not read vendor file formats, has no model of the ground, and its simulated events are model assumptions, not measurements.

## Install
Download the repository (Code, Download ZIP, or `git clone`), open MATLAB in its folder and run `addpath("toolbox")`. Or run `buildtool package` (R2023a or later) and double-click `release/DAS_Simulation_Toolbox.mltbx`. R2022a or later ([tested releases](docs/RELIABILITY.md)).

**Next, open `toolbox/doc/GettingStarted.mlx`.**

## Five-line example
```matlab
dev = dasim.device("generic", FiberLength=1000, PulseRate=2000);   % interrogator and fibre
rec = dasim.simulate(dev, dasim.event("walking", Position=400), Duration=2, Seed=1);
out = dasim.process(rec);                                           % elongation per channel and time
hit = dasim.detect(out);                                            % hit.position [m], hit.score
dasim.plotWaterfall(out, hit, Truth=rec.truth)
```

## On real recordings
On 16 public recordings from one cable the default detector found 40 % of the labelled events within 10 m (22-60 % over recordings): 88 % for tampering and manholes, 10 % for longboards and general activity. An alarm list (`Alarms=true`) found 61 % (41-77 %) with its first three alarms, where random alarms find 31 %. The recordings were seen during development; the numbers hold for this cable only ([limits](validation/MULTI_ALARM_RESULTS.md)).

## More
[Tutorials](docs/tutorials), [how-to](docs/how-to), [explanations](docs/explanations), [reference](docs/reference), [reliability](docs/RELIABILITY.md), [CONTRIBUTING](CONTRIBUTING.md). Cite with `CITATION.cff`. MIT license.
