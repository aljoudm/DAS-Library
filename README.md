# DAS Simulation Toolbox

MATLAB toolbox (namespace `dasim`, base MATLAB only) that simulates phase-sensitive OTDR (distributed acoustic sensing, DAS) recordings of intrusion events, reads recordings made by an interrogator, finds events, and tests detectors on simulated and measured data.

The toolbox does not control or replace an interrogator: it simulates one, and it reads recordings that an interrogator has made.

![A simulated walking person on a 1 km fibre: time against position, with the detected and the true position](images/first_event.png)

**For whom.** Students and researchers who want to see how pulse length, gauge length and distance shape a DAS recording, build labelled data sets for a classifier, or test a detector fairly.
**What it does not do.** It is not a processing package for recorded data (see [Which tool should I use?](docs/explanations/which-tool.md)), does not read vendor file formats, has no position-resolved model of the ground, and its simulated events are model assumptions, not measurements.

## Install
Download the repository (Code, Download ZIP, or `git clone`), open MATLAB in its folder and run `addpath("toolbox")`. Or build an installable package with `buildtool package` (needs R2023a or later) and double-click `release/DAS_Simulation_Toolbox.mltbx`. Base MATLAB only; R2022a or later (the tests pass on R2022a to the latest release on Linux, Windows and macOS, see [docs/RELIABILITY.md](docs/RELIABILITY.md)).

## Five-line example
```matlab
dev = dasim.device("generic", FiberLength=1000, PulseRate=2000);   % interrogator and fibre
rec = dasim.simulate(dev, dasim.event("walking", Position=400), Duration=2, Seed=1);
out = dasim.process(rec);                                           % elongation per channel and time
hit = dasim.detect(out);                                            % hit.position [m], hit.score
dasim.plotWaterfall(out, hit, Truth=rec.truth)
```

## What a detection result on real recordings looks like
On 16 public recordings from one cable (Brno data set) the default detector found 40 % of the labelled events within 10 m (95 % interval over recordings 22-60 %): 88 % for tampering with the cable and opening manholes, 10 % for longboards and general background activity, where other activity is always present. An alarm list (`Alarms=true`) found 61 % (41-77 %) with its first three alarms, where random alarms would find 31 %. These recordings were seen during development; the numbers hold for this cable only ([details and limits](validation/MULTI_ALARM_RESULTS.md)).

## Where to go next
[Tutorials](docs/tutorials), [how-to pages](docs/how-to), [explanations](docs/explanations), [reference](docs/reference), [validation studies](validation/), [reliability table](docs/RELIABILITY.md), [CONTRIBUTING.md](CONTRIBUTING.md), [CHANGELOG.md](CHANGELOG.md). `help dasim.detect` documents every function with units, an example and limits.

## Cite and license
`CITATION.cff` (Almousa, Almalki). MIT license, `license.txt`.
