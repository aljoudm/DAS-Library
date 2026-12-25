# Rules for the comparison with the original engine (written BEFORE measuring)

Same scenarios, two tools. **Original** = the frozen phi-OTDR engine and the window helper of the original repositories (read only, never edited; the folder is given as a
variable `origRoot`, no path is stored here). **dasim** = this library. Only numbers are reported; no word like "easier" is used. Every measure where the original is better is listed.
Defaults of each tool are used; GaugeLength is not changed to improve a match (a sensitivity table at 4, 10, 20 m is added, below).

## Scenarios
- **A, one walking event**: 300 m window, pulse rate 2000 Hz, 2 s, event at 150 m, coupling 1, seed 1, no start distance. Output: detected position and score.
  Original: `das_window('walking', 0, 1, 1, cfg)` (the helper of the original repositories; the event is always at the window centre). dasim: device, event, simulate, process, detect.
- **B, small labelled data set**: 6 intrusion classes (walking, running, digging, climbing, vehicle, animal) x 3 windows = 18 windows, 300 m, 2 s, about 500 Hz output, seeds 1, 11, 21, ...
  Original: a loop over `das_window` writing the arrays and a labels file (minimal script, columns id, class, position, snr, coupling, seed; saved as .mat and .csv).
  dasim: one call of `dasim.makeDataset` (HDF5 + CSV). The scripts are in this folder: `orig_walking.m`, `dasim_walking.m`, `orig_dataset.m`, `dasim_dataset.m`.

## Measures (all computed by `measureComparison.m`)
1. **Lines the user writes**: non-blank, non-comment lines of the script (including the lines that put the tool on the path).
2. **Settings reachable by an argument** (no file edit), out of a fixed list written here: A: event type, event position, coupling, step interval, ring frequency, fibre length, pulse rate,
   duration, gauge length, seed (10). B adds: windows per class, class list, position changes between windows, output rate, train/validation/test split (15).
   Rule: counted if the function the script calls accepts it as an argument (evidence = its signature). The check is made in `measureComparison.m` by calling with the argument and looking at the result.
3. **Files executed**: distinct `.m` files of the tool executed in the scenario (MATLAB profiler, one run), and their non-blank non-comment lines.
4. **Numeric literals other than 0, 1, 2** in those files (comments and strings removed): a count of hard-coded values on the call path.
5. **Toolboxes checked out** during the scenario (`license('inuse')`, fresh MATLAB process).
6. **Run time**: 5 consecutive runs in a fresh MATLAB process, all five values, wall clock (the first includes loading).
7. **Difference in the output**:
   - A: with the SAME elongation waveform fed to both engines (the original's own `das_waveform` output used as a custom waveform in dasim), the relative L2 difference of the recovered dL
     (original `process_das` against `dasim.process` without position correction), the detected position and score of each tool. Then the same at gauge 4, 10, 20 m on both sides, and with dasim at that gauge
     against the original at its default (sensitivity table; nothing is tuned).
   - B: array size, determinism (same call twice gives identical arrays), the SNR label of the same seed and class, the median event rms per class, label columns written, quantities that vary between windows.
8. **Size of the library** (separate row): non-blank non-comment lines of all `.m` files of dasim (`+dasim`), and of the original folders it replaces (engine + the window and waveform helpers). Tests and examples excluded.

## Not measured
Correctness against physics (see the tests), quality of the labels, anything about real recordings, documentation length, learning time.
