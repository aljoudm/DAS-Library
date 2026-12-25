# Part B: the corrected test, final recordings scored once (rules: CROSS_BASELINE_RULES2.md, detector: FROZEN.md)
Scripts: `tileData, tileScores, tileReport, devAttempt, finalTest`; every dev attempt: `DETECTOR_ATTEMPTS.csv` (19 rows, also the bad ones); numbers: `results/final_*.csv`.
Why the old matched-pool results are replaced (and kept in `CROSS_BASELINE_RESULTS.md`): the quiet definition ignored the mirror copy (MIRROR_RESULTS.md), hidden activity (HIDDEN_RESULTS.md) and the edge effect (EDGE_RESULTS.md).

## What was scored
Every tile (300 channels, step 100, every 8 s piece, 2 s real data on both sides) of every recording of the stage, not windows cut around events. Unit = labelled curve x 8 s piece x copy (direct / mirror, S0 = 1632); an event is found at **either** copy when the tile of that copy is above the threshold and its maximum lies within 10 m of that copy's path. Thresholds: 95 % quantile of the 98 dev quiet tiles (no label, no mirror copy, no hidden activity > 5 %, not the first/last piece). Final = longboard, longboardroad, manipulation, openingclosing, regularshit (82 units, 33 quiet tiles); seen = walking (121933), fence, auto4 (144655) (34 units, 12 quiet tiles). Limit: the final recordings were looked at in figures and their recordings fed the old quiet windows and baselines; their labels were not scored as events before. Quiet tiles of different positions of one recording overlap (step 100), so the quiet tiles are not independent; the intervals are Wilson intervals over units (units of one curve and recording are not independent either) and are therefore too narrow.

## Final recordings (either copy; 95 % intervals)
| detector | detected | found (detected and within 10 m) | within 10 m, any score (chance) | false alarms on 33 quiet tiles | AUC |
|---|---|---|---|---|---|
| v0 | 0.77 (0.67-0.85) | **0.49 (0.38-0.59)** | 0.61 (0.38) | 0/33 (upper 10 %) | 0.993 |
| B | 0.70 (0.59-0.78) | 0.34 (0.25-0.45) | 0.41 (0.19) | 0/33 | 0.996 |
| v0+Base | 0.65 (0.54-0.74) | 0.46 (0.36-0.57) | 0.56 (0.38) | 0/33 | 0.998 |
| B+Base | 0.71 (0.60-0.79) | 0.30 (0.22-0.41) | 0.37 (0.19) | 0/33 | 0.992 |
| B+Base(2-200) | 0.78 (0.68-0.86) | 0.33 (0.24-0.44) | 0.37 (0.19) | 0/33 | 0.994 |
| **frozen** (ratio 2-200, persistence 5, zones 4) | 0.72 (0.61-0.81) | **0.26 (0.17-0.36)** | 0.33 (0.19) | 0/33 | 0.996 |
| frozen + two-copy option | 0.79 (0.69-0.87) | 0.26 (0.17-0.36) | 0.29 (0.19) | 0/33 | 0.996 |
Dev numbers of the frozen detector were found 0.49, detected 0.92: **the improvement found on the dev recordings did not carry over to the final recordings.** On the final recordings the plain whole-piece mean (v0) finds the most (0.49), and none of the block detectors beats it in position. All detectors are above chance in the position, but only v0 and v0+Base clearly.
By recording (found, v0 / frozen): manipulation 22/23 vs 12/23, openingclosing 14/18 vs 5/18, longboard 4/6 vs 4/6, longboardroad 0/14 vs 0/14 (detected 4 and 5 of 14), regularshit 0/21 vs 0/21 (detected 12 and 7 of 21; the labelled position is not where the maximum is). Fast vehicles in longboardroad (events shorter than 2 s in a piece) and the 'regularshit' recording are not found by any of them.
Position error of the detected events (median, m; 25-75 %): v0 2.2 (0.5-36.7), v0+Base 1.4 (0.5-14), B+Base 3.1, frozen 3.8 (0.6-80.7).
False alarms per hour per 300 channels (5 % per 8 s tile = 22.5 per hour by construction): none seen on 33 quiet tiles (0/33; upper 95 % bound 10.4 % = 47 per hour); on the 12 seen quiet tiles also none. The thresholds from the 98 dev tiles are therefore conservative for these recordings, or the final recordings have few quiet tiles of the same kind as the dev ones; the data cannot say which.
Seen recordings (34 units): found v0 0.12, B 0.18, v0+Base 0.06, B+Base 0.29, B+Base(2-200) 0.41, **frozen 0.56 (0.39-0.71)**, frozen+mirror 0.47; detected 0.71 / 0.56 / 0.41 / 0.65 / 0.82 / 0.74 / 0.74. So the order of the detectors is the opposite of the final recordings: on 3 recordings the frozen detector is best, on 5 it is not.

## Scan of whole recordings (all tiles; share of tiles with an alarm)
| | event tiles | tiles with hidden activity or a label nearby | quiet tiles |
|---|---|---|---|
| final, v0 / frozen | 0.70 / 0.64 | 0.33 / 0.36 | 0 / 0 |
| seen, v0 / frozen | 0.46 / 0.72 | 0.14 / 0.23 | 0 / 0 |
Alarms in the second column are not false alarms in the sense of the rules (there is real unlabelled activity or a labelled event nearby), they are reported separately because a deployed system would raise them.

## What can and cannot be said
* On these recordings, with the labels used here, an alarm at the 95 % threshold is raised for about 0.7 of the event tiles (0.65-0.79 depending on the detector) and for none of 45 quiet tiles; the position is right (within 10 m) in about 0.26-0.49 of them (chance 0.19-0.38).
* **The detector improved on the dev recordings (found 0.36 -> 0.49) does not do better on the final recordings (0.30 -> 0.26) and is not recommended as a default**; the choice of 19 attempts on 91 dev units probably fitted the dev recordings. The honest result of the improvement attempts is: nothing of what was tried helps in the final test.
* The test says nothing about other cables, sites or interrogators; all labels are from one dataset and mostly one day.
* A second data set (Cao et al. 2023) was not used: the terms and the size could not be read (publisher page not reachable by this tool).

## Part C: the improved detector in simulation, and in the library
`dasim.detect(out, BlockSeconds=0.5, Evidence="ratio", Persist=5, Band=[2 200], Baseline=base)` (+ vector `Threshold` for zones, `MirrorSum` for returning cables), all off by default, tests `tests/test_evidence.m`. Simulation check (`simEvidence.m`, 20 simulated sites x 20 events (walking, running, vehicle, sine; strength 0.05-3) and 100 calibration + 100 check quiet runs, assumed noisy channels, the same runs for every detector; threshold of each = its own 95 % quantile of the calibration runs):
| detector | detected | found (within 10 m) (95 %) | quiet check runs above threshold |
|---|---|---|---|
| v0+Base | 0.780 | 0.768 (0.724-0.806) | 0.02 |
| B+Base | 0.845 | 0.833 (0.793-0.866) | 0.02 |
| ratio | 0.848 | 0.833 (0.793-0.866) | 0.03 |
| ratio + persistence 5 | 0.833 | 0.815 (0.774-0.850) | 0.02 |
In simulation the new evidence is not worse than B+Base beyond the interval (0.815 against 0.833). It is not better either, and on the real final recordings it was worse (FINAL section above). **No default was changed.** The two-copy option is not simulated (the simulator has no second copy).

## Part 2: two checks of the final test (no new tuning, no new scores)
`finalGroups.m` and `finalZone.m` recompute the scores with the same frozen variants; the counts are checked against the saved final test (they agree for all 21 rows) before anything else is done. Tables: `results/quiet_places.csv`, `final_groups.csv`, `final_same_zone.csv`.

### 1. Where are the quiet tiles?
**The quiet tiles and the event tiles lie in different parts of the cable.** Quiet tiles (no label, no mirror copy, hidden activity <= 5 %, not an edge piece) have centre channels (quantiles 5/25/50/75/95 %): dev 551/651/851/951/1051, final 466/651/851/1051/1151, and they start between channel 301 and 1300 in every recording. The event tiles of the final recordings have centres 155/176/825/1456/1477 (dev events 134/251/815/1381/1498): most labelled events are near the two ends of the used cable (channels 120-250 and, as mirror copy, 1380-1510), the quiet tiles are in the middle. Three of the five final recordings (longboard, longboardroad, regularshit) have **no** quiet tile at all (0 of their tiles); manipulation has 31 and openingclosing 2. Only 20 of the 161 final event units have a quiet tile (from any recording) that starts within 150 channels of their tile.
**Consequence.** "Detected 0.77" and "AUC 0.99" compare event tiles at the ends with quiet tiles from the middle, so they partly measure the difference between places (a fixed cable section, its coupling, its usual traffic), not only "event against no event". Neither number is evidence that the detector separates event from quiet at the same place. Same-zone comparison (`finalZone.m`; only tiles with centre channel 400-1200, quiet tiles of dev and final from the same zone for the threshold): **13 final event units (2 labelled curves) and 131 quiet tiles.** Detection at 5 % false alarms: v0 0.31, B+Base(2-200) 0.31, frozen 0.23 (interval over curves 0 to 0.57 or 0.43); AUC of event units against zone quiet tiles 0.83, 0.86, 0.87. These are far too few events (2 curves) to say more; the honest statement is that **no real test of "same place" exists in these recordings**, and the AUC of 0.99 should not be quoted without this.

### 2. Final test in two groups (found = detected and within 10 m; either copy; 4000 bootstrap resamples over labelled curves, not over units)
| detector | A manipulation + openingclosing (41 units, 34 curves) | B longboard + longboardroad + regularshit (41 units, 16 curves) | all (82 units, 50 curves) |
|---|---|---|---|
| v0 | **36/41 = 0.88 [0.76-0.98]** | **4/41 = 0.10 [0.00-0.26]** | 40/82 = 0.49 [0.33-0.67] |
| B | 0.56 [0.39-0.72] | 0.12 [0.00-0.30] | 0.34 [0.21-0.50] |
| v0+Base | 0.83 [0.71-0.93] | 0.10 [0.00-0.27] | 0.46 [0.32-0.64] |
| B+Base(2-200) | 0.51 [0.33-0.68] | 0.15 [0.00-0.36] | 0.33 [0.19-0.49] |
| frozen | 0.41 [0.28-0.55] | 0.10 [0.00-0.27] | 0.26 [0.15-0.38] |
| frozen + mirror | 0.39 [0.24-0.54] | 0.12 [0.00-0.28] | 0.26 [0.15-0.39] |
(Your count 36 of 41 and 4 of 41 for v0 is confirmed.) The detection rate (score above threshold) is 1.00 for every detector in group A and 0.29-0.59 in group B. The two groups differ completely: the mean of 0.49 describes neither. The group-B recordings are exactly the ones with no quiet tile, so their threshold comes from other places and other recordings; the split by group therefore also separates "own quiet tiles exist" from "none exist". The groups are also different kinds of activity (see 3). The ranking of detectors in A (v0 best, frozen worst) is the same as overall.

### 3. What do the names mean? (checked in the article; not guessed)
The article (Tomasov et al. 2025, Sci Data 12:793) could not be read on nature.com (HTTP 503 three times); about 63 % of the Europe PMC full text was read. It says: **manipulation** = "tampering with fiber cables" (security group; which part of the cable is not stated); **openclose** = opening and closing manholes where the fibres are housed (which part is not stated); **regular** = "general background activity": driving cars, running, walking on campus, commuting on longboards (so "regular" overlaps the other folders); **longboard** = commuting on longboards. **Not described in the part read:** the cable part for any of them, `longboardroad`, `regularshit` (a file name only), whether the fibre returns along its own route (found by us in Part A from the data, not from the article), and any statement about simultaneous activity. So we know that group A is deliberate handling of the cable/manholes (a local, strong disturbance of the cable itself) and group B is walking/transport activity on campus, which is a weaker, moving, often simultaneous source. That is a reading of the folder names, not a label of the data set.
