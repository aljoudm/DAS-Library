# DAS Simulation Toolbox

MATLAB toolbox (namespace `dasim`) that simulates phase-sensitive OTDR (distributed acoustic sensing, DAS) recordings of intrusion events, reads recordings that were made by an interrogator, finds events, and tests detectors on simulated and on measured recordings. Base MATLAB only, no other toolbox.

The toolbox does not control or replace an interrogator: it simulates one, and it reads recordings that an interrogator has made.

![A simulated walking person on a 1 km fibre: time against position, with the detected and the true position](images/first_event.png)

## Install
Build the package with `buildtool package` (it writes `release/DAS_Simulation_Toolbox.mltbx`, no release has been made yet) and double-click it in MATLAB, or run `matlab.addons.toolbox.installToolbox("release/DAS_Simulation_Toolbox.mltbx")`. Without the package: add the folder `toolbox` to the path with `addpath("toolbox")`.
Tested on MATLAB R2026a; other releases have not been tested yet (the CI workflow runs several).

## Five-line example
```matlab
dev = dasim.device("generic", FiberLength=1000, PulseRate=2000);   % interrogator and fibre
rec = dasim.simulate(dev, dasim.event("walking", Position=400), Duration=2, Seed=1);
out = dasim.process(rec);                                           % elongation per channel and time
hit = dasim.detect(out);                                            % hit.position [m], hit.score
dasim.plotWaterfall(out, hit, Truth=rec.truth)
```
Positions are distances along the fibre in metres.

## Where to go next
* `toolbox/doc/GettingStarted.mlx` (opens after install) and the Live Scripts in `toolbox/examples`: first event, choose a pulse and gauge length, how far can I detect, make a labelled data set, load your own recording, test your own detector.
* `help dasim.detect`, `dasim.evaluate`, `dasim.checkQuiet`, ... : every function documents its inputs with units, outputs, an example and its limits.
* [docs/REFERENCE.md](docs/REFERENCE.md): all functions, the event types, what is validated and what is not.
* [validation/](validation/): studies against measured recordings, with their rules, limits and negative results (start with `FINAL_RESULTS.md`).
* [CHANGELOG.md](CHANGELOG.md), [CONTRIBUTING.md](CONTRIBUTING.md), [docs/BEST_PRACTICES.md](docs/BEST_PRACTICES.md), [docs/PLAN_STRUCTURE.md](docs/PLAN_STRUCTURE.md).

## Cite and license
See `CITATION.cff`. MIT license, `license.txt`.
