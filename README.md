# DAS-Library

MATLAB library that simulates phase-sensitive OTDR (distributed acoustic sensing, DAS) recordings of
intrusion events and exports labelled data. Namespace: `+dasim`. Base MATLAB only (no toolboxes).

**Status: version 0.1 is under construction.** Available so far: `dasim.device`, `dasim.fiber`, `dasim.event`, `dasim.simulate`, `dasim.process`, `dasim.detect`, `dasim.plotWaterfall`. Labelled-data export comes next. The full README (install, device table, assumptions, limits) is written in the last step of version 0.1.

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

## Tests

```matlab
cd tests
runAllTests                      % fast tests, about 1 minute
runAllTests(IncludeSlow=true)    % also the slow tests (position study, Step 3 gate, example): several minutes
```

A complete first example is in `examples/ex01_first_event.m`.

## License

MIT, see [LICENSE](LICENSE).
