# Changelog
## Unreleased
### Renamed (no release yet, no old names are kept; numbers and defaults unchanged)
| old | new |
|---|---|
| `dasim.calibrate` | `dasim.calibrateThreshold` |
| `dasim.dataset` | `dasim.makeDataset` |
### Added
* `Alarms=true` (with `LocalWindow`, `MinSeparation`, `MaxAlarms`) in `dasim.detect`: a list of several alarms (off by default).
* `dasim.version`, `dasim.reproduce`: recordings (`rec.Version`, `rec.Events`, `rec.Options`), thresholds, `dasim.evaluate` results and data set files store the version and all options and seed; a recording is repeated from them.
* `dasim.exportDASCore`: HDF5 file that DASCore opens (tested with 0.1.25).
* `detect` stops with `dasim:detect:nonFinite` when the recording holds NaN or Inf (before: undefined result).
* MATLAB Project `dasSimulation.prj` (with `resources/project`), icon `images/dasSimulation.png`, packaging with `ToolboxOptions`, an `arguments` block in `dasim.comparePath`, documentation in `docs/` (tutorials, how-to, explanations, reference), `docs/RELIABILITY.md`.
* `dasim.evaluate`, `dasim.checkQuiet`.
* `EdgePad` option in `dasim.detect`, `dasim.channelBaseline`, `dasim.noiseFromRecording` (off by default).
* `Evidence="ratio"`, `Persist`, `MirrorSum` and per-zone `Threshold` in `dasim.detect` (off by default).
### Changed
* **Default change:** `dasim.noiseFromRecording` has `EdgePad=true` by default (was false); stored results of validation scripts use `EdgePad=false` explicitly.
* Error messages say how to correct the input.
* The repository is called `dasSimulation`.
### Structure
* Files moved to `toolbox/`; build with `buildtool`.
