# Comparison with the original engine: numbers (rules: RULES.md, written before measuring)

(Counts re-measured after the detector options were added to dasim, 2026-12-25.) Original = the frozen phi-OTDR engine plus the window helper of the original repositories (read only). Run by `measureComparison(origRoot, dasimRoot)`; tables in `results/`.
Timings come from a fresh MATLAB process per script, five consecutive runs (the first includes loading).

**CORRECTION (run time).** The first version of this file reported the original as faster (0.64 s and 0.85 s) and dasim as about 4 times slower in scenario B. That was a measurement error of the harness: the original engine calls the global `tic` inside its own code (`simulate_waterfall`), which resets the timer that the harness was reading with a bare `toc`, so only the last part of each original run was timed. The harness now uses `t0 = tic; ...; toc(t0)`. The numbers below are the corrected ones; the earlier claim that the original is faster is withdrawn. Per window, measured inside one session: original `das_window` 0.19-0.20 s, dasim simulate + process 0.12-0.13 s.

## Scenario A: one walking event (300 m, 2000 Hz, 2 s, seed 1)
| measure | original | dasim |
|---|---|---|
| lines the user writes | **4** | 5 |
| files executed / their code lines | **12 / 409** | 16 / 807 |
| numeric literals other than 0, 1, 2 in those files | **103** | 139 |
| toolboxes checked out | 1 (Signal Processing) | **0** |
| run time, median (min-max) [s] | 1.03 (0.91-2.14) | **0.32 (0.27-0.96)** |
| settings reachable by an argument, of 10 | 6 | **10** |

Not reachable in the original helper (needs a file edit): event position (fixed at the window centre), step interval, ring frequency, gauge length.

## Scenario B: 18 labelled windows (6 classes x 3)
| measure | original | dasim |
|---|---|---|
| lines the user writes | 14 | **4** |
| files executed / their code lines | **12 / 409** | 18 / 879 |
| numeric literals on the call path | **103** | 165 |
| toolboxes checked out | 1 (Signal Processing) | **0** |
| run time, median (min-max) [s] | 4.84 (4.77-7.29) | 3.64 (3.51-5.46) (similar: the spread is larger than the gap) |
| settings reachable by an argument, of 15 | 7 | **15** |
| label columns written / columns that vary between windows | 6 / 2 | **20 / 12** |
| array size (window x time x channel) | 18 x 1000 x 140 | 18 x 1000 x 140 |
| same script twice gives identical arrays | yes | yes |
In scenario B the original script writes a .mat and a .csv; dasim writes HDF5 and a .csv with a train/validation/test split. About 1.2 s of the dasim time is file writing (profile of one run: simulate 2.4 s of 4.3 s, HDF5 writing 0.6 s, process 0.24 s); the original adds about 0.5 s per run for setting up its paths (setup_paths) in both scenarios.

## Size of the libraries (separate row; tests and examples excluded)
| | files | code lines |
|---|---|---|
| dasim (`+dasim`) | 26 | 1150 |
| original engine (every file of the frozen copy) | 18 | 508 |
| original window and waveform helpers | 2 | 53 |
| original engine + helpers | **20** | **561** |

## Difference in the output (scenario A, the same elongation waveform in both engines)
Relative L2 difference of the recovered dL (original `process_das` against `dasim.process` without position correction) and the detected position, for the three gauge lengths. The gauge is changed on both sides identically; dasim at that gauge against the original at its default of 20 m is the second row of each pair. Nothing was tuned.
| dasim gauge [m] | original gauge [m] | relative difference of dL | original position [m] / score | dasim position [m] / score |
|---|---|---|---|---|
| 4 | 4 | 0 | 170 / 6.6 | 149.3 / 36.0 |
| 4 | 20 | 1.12 | 156 / 6.8 | 149.3 / 36.0 |
| 10 | 10 | 0 | 151 / 4.5 | 146.3 / 72.1 |
| 10 | 20 | 0.96 | 156 / 6.8 | 146.3 / 72.1 |
| 20 | 20 | 0 | 156 / 6.8 | 149.3 / 175.5 |
The recovered dL is identical when the settings are identical (difference 0 at every gauge); a different gauge gives a different signal (about 1). The positions differ because dasim shifts the axis by the delay of the pulse kernel (the true position is 150 m) and the two scores are different statistics (original: max/median of the activity after removing < 5 Hz; dasim: band energy 8-200 Hz), so their values cannot be compared.

## Scenario B outputs (not the same random draws, so the values are not expected to agree)
Median over the 3 windows of each class of the largest rms over channels [nm], and of the SNR label [dB]: original walking 6.1, running 16.8, digging 9.7, climbing 23.6, vehicle 10.9, animal 2.6 (SNR 34.8 in all, one distance); dasim 9.0, 26.5, 13.8, 27.4, 14.2, 5.8 (SNR 31.3-32.9: the data set draws position, coupling and a start distance per window).

## Where the original is better (every row above in bold on the original side)
- fewer files, lines and numeric literals on the call path (scenario A: 409 against 807 code lines; B: 409 against 879), and a smaller library: 561 against 1150 code lines;
- scenario A: 4 user lines against 5;
(The run-time rows are no longer in this list: after the correction the two are similar in scenario B (3.64 against 4.84 s, spread larger than the gap) and dasim is faster in scenario A (0.32 against 1.03 s, which includes about 0.5 s of path set-up in the original); the spread of the runs is 0.27-0.96 and 3.51-5.46 s for dasim, 0.91-2.14 and 4.77-7.29 s for the original, which is larger than the gap in B.)
Where dasim is better by the numbers: run time in scenario A, lines in B (4 against 14), toolboxes (0 against 1), settings reachable by an argument (10 and 15 against 6 and 7), label columns (20 against 6), position axis within 1 m of the true position at 20 m gauge (149.3 m) against 6 m (156 m; the original axis is not corrected for the pulse-kernel delay).
Not measured: correctness against physics, documentation, learning time.
