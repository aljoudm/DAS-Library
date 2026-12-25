# Changelog
## Unreleased
### Renamed (no release yet, no old names are kept; numbers and defaults unchanged)
| old | new |
|---|---|
| `dasim.calibrate` | `dasim.calibrateThreshold` |
| `dasim.dataset` | `dasim.makeDataset` |
### Added
* `dasim.evaluate`, `dasim.checkQuiet`.
* `EdgePad` option in `dasim.detect`, `dasim.channelBaseline`, `dasim.noiseFromRecording` (off by default).
* `Evidence="ratio"`, `Persist`, `MirrorSum` and per-zone `Threshold` in `dasim.detect` (off by default).
### Changed
* Error messages say how to correct the input.
### Structure
* Files moved to `toolbox/`; build with `buildtool`.
