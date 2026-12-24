# DAS-Library

MATLAB library that simulates phase-sensitive OTDR (distributed acoustic sensing, DAS) recordings of
intrusion events and exports labelled data. Namespace: `+dasim`. Base MATLAB only (no toolboxes).

**Status: version 0.1 is under construction.** Only the device description (`dasim.device`, profiles)
exists so far. The full README (install, example, device table, assumptions, limits) is written in the
last step of version 0.1.

```matlab
dev = dasim.device("generic", FiberLength=2000, PulseRate=2000);   % see profiles/generic.json
dasim.device("generic", FiberLength=2000, PulseRate=2000, Verbose=true);   % prints every value and its tag
```

Every default value carries a tag: `[TYPICAL: source]`, `[ASSUMED]` or `[SIM SETTING]`.
Positions are distances along the fibre in metres.

## Tests

```matlab
cd tests
runAllTests
```

## License

MIT, see [LICENSE](LICENSE).
