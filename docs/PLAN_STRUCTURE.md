# Audit of the public interface and plan for the structure
## 1. Public functions (all in `+dasim`)
| Function | Purpose | Inputs | Outputs | Proposed change |
|---|---|---|---|---|
| `device` | interrogator and fibre settings | profile name, name-value | struct `dev` | none |
| `fiber` | fibre layout | name-value | struct | none |
| `event` | one event | type, name-value | struct | none |
| `simulate` | raw simulated recording | dev, events, name-value | struct `rec` (`rec.truth`) | none |
| `process` | raw to elongation per channel | rec | struct `out` | none |
| `detect` | strongest event, position, score | out, name-value (`Band, EdgeChannels, Smooth, Threshold, BlockSeconds, Pool, Normalize, Baseline, EdgePad, Evidence, Persist, MirrorSum`) | struct `hit` (lower-case fields: `position, score, channel, detected`) | none to the names (stable since the first studies); the fields stay lower case in `hit`, the result structs of the new functions use capital names: documented in each help text |
| `calibrate` | threshold for a false-alarm rate | dev, name-value | struct | **rename `calibrateThreshold`** (a verb with an object: the name said nothing about what is calibrated) |
| `dataset` | labelled windows to HDF5 | dev, file, name-value | info struct | **rename `makeDataset`** (a function name is a verb; pairs with `readDataset`) |
| `readDataset` | read that file | file | struct | none |
| `importRecording` | measured data into the toolbox | matrix or file, rate, spacing | struct `out` | none |
| `noiseFromRecording` | noise model from quiet recordings | recordings, name-value (+`EdgePad`) | struct | none |
| `channelBaseline` | quiet energy per channel | recordings, name-value (+`EdgePad`) | struct | none |
| `checkQuiet` | are the "quiet" recordings quiet | recordings, name-value | struct with `Problems` | new |
| `evaluate` | detector against labels | detector, recordings, labels, name-value | struct | new |
| `comparePath` | hit against the true path | hit, truth | struct | none |
| `plotWaterfall` | figure | out, hit, name-value | figure | none |
| `about` | version and sources | none | text | none |
Options with the same meaning use the same name in all functions (`Band`, `Seed`, `Duration`, `Baseline`, `EdgePad`). Output fields of struct results: capital first letter in the new functions; the old `hit` fields are lower case. This is the only inconsistency left; it is kept because every stored script and test reads `hit.position`.

## 2. Renames (no old names are kept: there is no release yet)
`dasim.calibrate` -> `dasim.calibrateThreshold`, `dasim.dataset` -> `dasim.makeDataset`. Every use (tests, examples, validation, comparison, docs) is changed in one commit and listed in `CHANGELOG.md`. No number, default or output changes with a rename (checked by the full test run).

## 3. Folder plan
```
dasSimulation/
  README.md  license.txt  CITATION.cff  CHANGELOG.md  CONTRIBUTING.md  buildfile.m  .gitignore  .gitattributes
  images/                 README figures (small)
  toolbox/                everything that users get
    +dasim/  (+internal)  profiles/  doc/GettingStarted.mlx  examples/*.mlx  functionSignatures.json
  tests/                  MATLAB Testing Framework, runAllTests.m
  buildUtilities/         example sources, packaging helpers
  validation/  comparison/  docs/   (stay in the repository, not packaged)
  data/sample/            small sample data (not packaged)
  .github/workflows/test.yml
```
Files are moved with `git mv` in a commit of their own (history is kept); the packaged toolbox contains only `toolbox/`.

## 4. Order
1. rename commit; 2. move commit; 3. buildfile, tests path, workflow; 4. help texts, `functionSignatures.json`; 5. GettingStarted, README; 6. package, install in a clean path, follow only the README.

## 5. State after the restructure
Renames, move, `buildfile.m` (`check`, `test`, `testSlow`, `examples`, `package`), `.github/workflows/test.yml`, `functionSignatures.json`, `GettingStarted.mlx`, six Live Script examples, short README, `.mltbx` all done. **Minimum release:** the tests were run on MATLAB R2026a only, so R2026a is the only release stated (package metadata and README). The workflow runs R2024b, R2025a, R2025b and the latest release; the minimum will be lowered to the oldest release whose CI run passes, not before. Stranger test: the package was installed into a MATLAB session with the default path restored and the working folder in an empty temporary folder; the five-line example of the README, `help dasim.evaluate`, `GettingStarted.mlx` and the six examples were found; the toolbox was uninstalled again.
Not done (see BEST_PRACTICES.md): MATLAB Project file (carries the folder name that will change), toolbox icon, "Open in MATLAB Online" badge.
