# Detector options for real recordings: results (rules: DETECTOR_V2_RULES.md, written before any run)

Baseline (`DETECTOR_RESULTS.md`, `results/detector_*.csv`: 4 of 55 events) is kept unchanged. Everything here is an OPTION; the default of `dasim.detect`, `dasim.calibrateThreshold` and `dasim.simulate` is the old one.
Options: `dasim.detect(out, BlockSeconds=0.5, Pool="max"|"mean", Normalize=true|false)`, `dasim.calibrateThreshold(..., Rule="robust")`, `dasim.simulate(..., NoisyChannels=struct(Fraction=0.05, Boost=10))`.
Run: `[M, S] = detectorStudyV2(root); [T, Q] = detectorV2Report(M, S, "dev");` (reading the windows once takes about 25 minutes).

## 1. Choosing, dev recordings only (31 event windows, 61 quiet windows; thresholds from the quiet windows of the other dev recordings)
| score | threshold rule | correct (95 % interval) | wrong position | missed | false alarms on quiet (95 %) | AUC |
|---|---|---|---|---|---|---|
| v0 baseline | Q quantile | 7 (11-40 %) | 2 | 22 | 2/61 = 3.3 % (0.9-11 %) | 0.90 |
| v0 | R robust (**c**) | 15 (32-65 %) | 10 | 6 | **12/61 = 19.7 %** (12-31 %) | 0.90 |
| A normalised (**a**) | Q | 2 (2-21 %) | 4 | 25 | 5/61 = 8.2 % | 0.71 |
| A | R | 7 (11-40 %) | 5 | 19 | 6/61 = 9.8 % | 0.71 |
| B short windows (**b**) | Q | 5 (7-33 %) | 5 | 21 | 2/61 = 3.3 % | 0.92 |
| **B** | **R** | **15 (32-65 %)** | 7 | 9 | **4/61 = 6.6 %** (2.6-16 %) | 0.92 |
| AB (**a + b**) | Q | 2 (2-21 %) | 4 | 25 | 5/61 = 8.2 % | 0.76 |
| AB (**a + b + c**, "combined") | R | 4 (5-29 %) | 2 | 25 | 2/61 = 3.3 % | 0.76 |

Selection rule (written before): most correct detections among the variants with at most 10 % false alarms on dev. v0 with R has 15 but 19.7 % false alarms, so it is excluded.
**Chosen: B (0.5 s blocks, best block) with the robust threshold R.** By class (dev, B+R): walking 0/6, running 5/5, vehicle 8/16, fence 0/2, construction 2/2; baseline: 0/6, 4/5, 1/16, 0/2, 2/2.
What each idea did, on dev: **(a) normalising each channel made it worse** (AUC 0.90 -> 0.71; it removes the energy of events that last a good part of the window, and of events seen in several blocks); **(b) short windows
kept the AUC (0.92) and the position, without gain at the old threshold**; **(c) the robust threshold gives most of the gain** (7 -> 15) but, with the old scores, at 19.7 % false alarms; blocks + robust threshold give the gain at 6.6 %.
The window-scale improvement is therefore a **threshold-rule effect first**; the block score keeps the false alarms near the target.

## 2. The check on the locked recordings (run once; a check, not an independent test)
Thresholds from all dev quiet windows. 24 locked event windows (walking 5, running 5, vehicle 2, fence 12), 15 locked quiet windows.
| | correct (95 %) | wrong position | missed | false alarms |
|---|---|---|---|---|
| baseline (v0, Q) | 3 (4-31 %) | 2 | 19 | 3/15 = 20 % (7-45 %) |
| chosen (B, R) | **12 (31-69 %)** | 3 | 9 | 3/15 = 20 % (7-45 %) |
By class (B+R): walking 0/5, running 5/5, vehicle 2/2, fence 5/12 (baseline 0, 2, 1, 0). Median position error of the correct ones 0.6 m. AUC 0.87 (baseline 0.81).
**False alarms 20 % on 15 quiet windows are far above the 5 % target** (both rules; few windows, wide interval); the improvement in detections is real in count but the false-alarm control is not shown on the locked recordings.
Dev + locked together (same protocol for both detectors: thresholds from dev quiet windows; 55 events, 76 quiet windows): baseline 10/55 correct with 5/76 false alarms; chosen (B+R) 27/55 correct with 7/76 false alarms.
The 4/55 of the first study (`DETECTOR_RESULTS.md`) used another protocol (leave-one-recording-out over all recordings) and is reported separately; it is not compared with 27/55.

## 3. Simulated checks of the option (B, 0.5 s blocks, max)
- **Old gates, default**: unchanged, 180/180 within limit (static), 100 % to the path and 96.9 % to the mid position (moving); every score above the highest background. All old tests pass.
- **Gates with the option**: static 180/180 within limit, every score above the highest background; moving: 100 % to the path (unchanged), **95.1 % to the mid-recording position (154/162; default 96.9 %, 157/162): a small loss**, all of the loss is the fast vehicle (15.2 m/s, a 60 m path in 4 s) on device 2: 4/6 -> 1/6. With the blocks the maximum moves to the block with the most energy, which for a moving source is a point of the path, not its mid-recording position.
  (`runGate(DetectArgs=...)`, `runGateMoving(DetectArgs=...)`; results in `tests/slow/gate_v2_option_result.txt`.)
- **Whole-window events** (a custom 50 Hz sine over the whole 4 s, 3 devices x 6 seeds; `results/detector_v2_simulation.csv`): event score above the highest background score in 6/6 runs for v0 and B on all devices;
  **A: 2/6; AB: 0-1/6 (the normalisation hides the event, as feared)**. The static vehicle (continuous noise) stays visible with all four (6/6), with a score about 5 times lower in A (9 against 46 on device 1).
- **Fixed noisy channels** (new simulator option, 5 % of the channels, noise x10, [ASSUMED], not fitted to any recording): walking at 200 m, device 1, 12 seeds.
  2 s recordings: v0 1/12 events above the highest background (clean fibre 12/12), B 1/12, A and AB 1/12 (hidden by the normalisation also on the clean fibre: with 4 blocks of 0.5 s the median background contains the event).
  8 s recordings (like the real windows): clean fibre v0 12/12, B 12/12; **noisy channels v0 2/12, B 4/12, AB 8/12** (but AB on the clean fibre 10/12, scores near 1.4 and it hides whole-window events). Position within the limit: v0 10/12, B 12/12.
  So the simulator now has the failure of the real data (loud fixed channels beat a weak event), and the block score helps a little; it does not remove the problem.

## 4. Summary
- Something improved on dev (7 -> 15 correct of 31 at 6.6 % false alarms) and on the locked check (3 -> 12 of 24), mainly because of the robust threshold; the block score keeps false alarms down; the normalisation does not help.
- Still 9 of 31 dev events and 9 of 24 locked events are missed, walking is not detected at all (0/11), and the false-alarm rate on the 15 locked quiet windows is 20 %, not 5 %. Not claimed: that the detector works on real recordings.
- Limits: 8 combinations were compared on 31 dev events (some selection effect); the locked recordings had been seen before; one interrogator, hand-drawn labels, a 10 m tolerance chosen beforehand; the robust rule is not exact for 5 %.

Note (2026-12-25): the noisy-channel simulations in section 3 were run when the option used the random stream Seed+3; it now uses Seed+4 (Seed+3 belongs to the dataset metadata), so the chosen channels of a given seed differ. Those runs were not repeated; the large study (`LARGE_STUDY_RULES.md`) uses Seed+4.


Where the windows lie on the cable (added 2026-12-26, from detector_windows.csv): 57 of the 76 quiet windows start at channel 600 or beyond, but only 6 of the 55 event windows do. The threshold, the false-alarm rate and the AUC therefore compare quiet windows from one part of the cable with event windows from another part; the false-alarm rates are not rates at the places of the events. In the wrong-position events the same fixed channels win in several recordings (channel 53 in walking, walking2 and fence; channels 91-99 in running and fence; 304 in walking); 10 of the 11 walking events have the maximum in the wrong place.
