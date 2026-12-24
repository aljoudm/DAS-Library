# DAS-Library

MATLAB library that simulates phase-sensitive OTDR (distributed acoustic sensing, DAS) recordings of
intrusion events and exports labelled data. Namespace: `+dasim`. Base MATLAB only (no toolboxes).

**Status: version 0.1 is under construction.** Available so far: `dasim.device`, `dasim.fiber`, `dasim.event`, `dasim.simulate`, `dasim.process`, `dasim.detect`, `dasim.plotWaterfall`, `dasim.calibrate`, `dasim.dataset`, `dasim.readDataset`. The full README (install, device table, assumptions, limits) is written in the last step of version 0.1.

```matlab
dev = dasim.device("generic", FiberLength=2000, PulseRate=2000);   % see profiles/generic.json
ev  = dasim.event("walking", Position=800);
rec = dasim.simulate(dev, ev, Duration=2, Seed=1);                  % rec.field, rec.z, rec.t, rec.truth
out = dasim.process(rec);                                           % out.dL, out.z, out.t
hit = dasim.detect(out);                                            % hit.position, hit.score
dasim.plotWaterfall(out, hit)
```

Every default value carries a tag: `[TYPICAL: source]`, `[ASSUMED]` or `[SIM SETTING]`.
Positions are distances along the fibre in metres.

### Detection with a threshold

`dasim.detect(out)` always returns the strongest position, even for a fibre at rest; `hit.detected` is then empty, never true.
To get a yes/no answer, calibrate a threshold on background-only recordings for a false-alarm rate you choose
(probability per recording, not per hour):

```matlab
cal = dasim.calibrate(dev, FalseAlarmRate=0.05, NumRuns=199, Duration=2);   % needs at least ceil(1/0.05)-1 = 19 runs
hit = dasim.detect(out, Threshold=cal.Threshold);                           % hit.detected is true or false
```

A rate of 1/x needs at least x-1 background runs for the threshold, and about 3x new background runs to verify it
(rule of three). The threshold holds only for the same device, Duration, StartDistance and detect options.

## Labelled data

```matlab
dev  = dasim.device("generic", FiberLength=300, PulseRate=2000);
info = dasim.dataset(dev, "data/set1.h5", WindowsPerClass=10, Seed=1);   % data/set1.h5 + data/set1.csv
D    = dasim.readDataset("data/set1.h5");                                % D.dL (window x time x channel), D.t, D.z, D.labels
```

Eight classes: walking, running, digging, climbing, vehicle, animal, background (environmental noise) and rest (no event).
Seed, position, coupling and StartDistance change from window to window and are written to the CSV
(id, window, class, position_m, source_position_m, snr_db, coupling, start_distance_m, seed, profile, split).
The split column (train / validation / test) is made per class; every window has its own seed, so no fibre is in two splits.
HDF5: `/dL` (window x time x channel, metres), `/t`, `/z`. A very small sample (24 windows, 2 MB) is in `data/sample`;
larger data sets are not committed (`data/` is ignored by git except the sample).

**The labels come from simulated waveforms.** Walking, digging and vehicle are model assumptions of the original
simulator; running, climbing, animal and background are assumed, with no source (see `dasim.event`). The coupling
spread (sigma 0.4) and the range of StartDistance (0-10 km) are assumed too. A classifier trained on this data has not
seen real recordings.

## Tests

```matlab
cd tests
runAllTests                      % fast tests, about 1 minute
runAllTests(IncludeSlow=true)    % also the slow tests (position study, Step 3 gate, example): several minutes
```

Examples: `examples/ex01_first_event.m` (detect one event), `examples/ex02_dataset.m` (write and read a labelled data set).

## License

MIT, see [LICENSE](LICENSE).
