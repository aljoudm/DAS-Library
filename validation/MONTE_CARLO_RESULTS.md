# Monte Carlo results (rules: `MONTE_CARLO_RULES.md`, written before the run)
10,002 runs (3 groups x 3334), 0 failed. Script `monteCarlo.m` (3 MATLAB processes in parallel, one per device, about 1.5 h each; the device-2 block of group 3 was rerun on its own after the others finished), report `monteCarloReport.m`.
Time estimate: the small trial took 134 s for 36 runs + 3 x 7 x 5 background runs; the full run needed about 1.5-2 h per device (under the 6 h limit, so **nothing was reduced**).
Tables: `results/monte_carlo_*.csv` (every run: `monte_carlo_runs.csv`). Figures (300 dpi): `figures/monte_carlo_detection.png`, `monte_carlo_position_error.png`, `monte_carlo_heatmap.png`.
**Group 3 differs from groups 1 and 2 in pulse rate (500 against 2000 Hz) and channel spacing (1.02 against 1-2 m)**, because AdaptNoise is locked (A2 did not pass). The study does not separate the effect of the noise model from the effect of that device change.

## Thresholds and false alarms (280 NEW background runs per device, group and detector, target 5 %)
Default detector: 2.9-7.1 % (every Wilson interval contains 5 %). **B+R: 8.2-17.5 %, clearly above 5 %** (device 1 group 3: 17.5 % [13.5-22.4]; device 1 group 1: 8.6 %). The robust threshold, taken from 60 runs per distance and interpolated, is too low; the B+R detection rates below are therefore **inflated relative to a true 5 % false-alarm rate** and must not be compared with the default detector's as if the false-alarm rates were equal. (`monte_carlo_background.csv`.)

## Detection (correct = detected and within the position limit)
B+R detection rate with 95 % Wilson interval, all event types, devices and distances mixed (`monte_carlo_by_strength.csv`):
| strength (Coupling) | clean | assumed noisy channels | measured model |
|---|---|---|---|
| 0.02-0.054 | 0.036 [0.02-0.05] | 0.009 [0.00-0.02] | 0.014 [0.01-0.03] |
| 0.054-0.15 | 0.114 [0.09-0.14] | 0.008 [0.00-0.02] | 0.039 [0.03-0.06] |
| 0.15-0.40 | 0.434 [0.40-0.47] | 0.026 [0.02-0.04] | 0.119 [0.10-0.15] |
| 0.40-1.1 | 0.808 [0.78-0.84] | 0.119 [0.10-0.15] | 0.397 [0.36-0.43] |
| 1.1-3.0 | 0.997 [0.99-1.00] | 0.397 [0.36-0.43] | 0.702 [0.67-0.74] |
By distance (all strengths), B+R: clean 0.62 (0-5 km) falling to 0.33 (25-30 km); noisy channels 0.27 to 0.016; measured model 0.43 to 0.07 (`monte_carlo_by_distance.csv`). The default detector is lower everywhere (figure; e.g. clean 0.53 to 0.19, with the lower false-alarm rate).
By device (B+R, all strengths): clean 0.48 / 0.45 / 0.50 for devices 1 / 2 / 3; noisy channels 0.13 / 0.06 / 0.15; measured model 0.35 / 0.15 / 0.28. Device 2 (R = 5 m) is the weakest wherever noise matters.
By type (B+R, clean group, all devices, `monte_carlo_by_type.csv`): moving vehicle 0.75 is found most often, then digging 0.56, static and moving running 0.50-0.51; static vehicle 0.38, static walking 0.35 and moving walking 0.33 least (the type names static/moving walking, running and vehicle are listed separately in the CSV).

## Position error of the detections (`monte_carlo_by_strength.csv`, `..._by_distance.csv`, bootstrap 95 % intervals in the CSVs)
Strong events, clean: median 0.7 m, 95th percentile 5-7 m (strength above 0.4). Weak events (below 0.15) and the noisy groups: the median stays 1-2 m only where the signal is clear; once the strength is below about 0.4 (noisy groups) or the distance is above 15 km the median jumps to 40-100 m and the 95th percentile is 150-280 m (the whole window is 400 m): the detections there are **noise peaks**, not events. A detection is "wrong position" in 0.2-12 % of the runs of a cell (`wrongPosition` column), and in clean runs the share of wrong detections is highest for the weakest strength (50 of 661 runs).

## Which factor matters most (`monte_carlo_factors.csv`; share of the variance of "correct" explained by the factor alone, B+R; default detector in the CSV is similar)
| factor | eta squared | spread of the rate over its levels |
|---|---|---|
| strength (5 bins) | 0.32 | 0.68 |
| group (clean / noisy channels / measured) | 0.11 | 0.36 |
| distance (6 bins) | 0.059 | 0.30 |
| event type (5 types) | 0.023 | 0.17 |
| device | 0.010 | 0.11 |
| position in the window (5 bins) | 0.0002 | 0.02 |
**Answer:** strength matters most, then the noise condition, then the distance; the event type, the device and the position matter little. These are marginal effects of random factors that may be correlated by chance (no causal claim); strength x distance cells are in `monte_carlo_strength_by_distance.csv` and the heat map.

## Doubts and what is not covered
* B+R false-alarm rates 8-18 % (above); the default detector's are on target. The gap between the two detectors is partly this.
* The noisy-channel group uses assumed values (5 %, 10x) and is much harsher than the measured model: measured-model detection is 2-3 times higher.
* The measured model comes from the Brno dev recordings only (13 recordings, no unit, no gauge); group 3 runs on a matching device (500 Hz, 1.02 m).
* The simulator's strength has no absolute scale; only ratios between runs are meaningful. Nothing here was checked against real recorded events (the locked recordings were not read).
* The tail of the position error is a property of "detected" noise peaks and depends on the threshold; the false-alarm rate is not repeated for the correct-detection counts.

## Addendum 1: fair comparison of the two detectors (`monteCarloFair.m`; rules: `MONTE_CARLO_RULES.md` Addendum 1)
No event run was simulated again; the saved scores were used. Both detectors got the same rule: 5 % quantile of the SET half (50 background runs per distance), checked on the other half (350 runs per device, group and detector; `results/monte_carlo_fair_falsealarms.csv`).
**False alarms on the CHECK half: 1.1-6.6 % for both detectors** (target 5 %): cells above 5 % are device 1 group 2 (6.0 %) and group 3 (6.3-6.6 %), all inside the 95 % interval of 5 % (the lowest bound is 4.0 %); the other cells are at or below 5 % (lowest 1.1 % [0.4-2.9], device 3 group 3 both detectors; conservative, fewer false alarms than the target). The two detectors now have the same false-alarm rate to within the noise of the check, so their detection rates can be compared.
Correct-detection rate over all runs, old (thresholds of the Monte Carlo: default 5 % quantile of 60 runs, B+R robust rule) and new (both quantile of 50), % with 95 % Wilson interval; difference = B+R minus default on the same event runs, with the exact interval from the discordant pairs (it does not include the uncertainty of the thresholds, which is the main source of uncertainty: use the two Wilson intervals instead):
| group | default old | default new | B+R old | B+R new | difference new |
|---|---|---|---|---|---|
| all (10,002) | 18.7 | 17.5 [16.8-18.3] | 28.3 | 21.5 [20.7-22.3] | +4.0 [3.8 to 4.1] points |
| clean | 37.4 | 36.2 [34.6-37.9] | 47.5 | 43.1 [41.4-44.8] | +6.8 |
| assumed noisy channels | 5.9 | 5.4 [4.7-6.2] | 11.5 | 8.5 [7.6-9.5] | +3.1 |
| measured noise model | 12.7 | 10.9 [9.9-12.0] | 25.8 | 13.0 [11.9-14.2] | +2.1 |
**Result:** about half of the old advantage of B+R was the false-alarm excess (old +9.6 points, new +4.0). A smaller advantage remains in every group and the intervals of the two detectors do not overlap for all runs, the clean group and the noisy-channel group; in the measured-model group the intervals overlap (10.9 [9.9-12.0] against 13.0 [11.9-14.2]: they just touch). By strength (`monte_carlo_fair_rates.csv`): B+R is ahead at every strength from 0.054 up in the clean group (for example 0.15-0.40: 23.3 against 35.3; 0.40-1.1: 61.1 against 73.4); at the weakest strengths both are near 0 and at the strongest clean bin 93.8 against 98.3.
The thresholds are interpolated between 7 distances and each rests on 50 runs per distance, so every rate above carries that threshold uncertainty; the same 100 background runs were used here as in the Monte Carlo (halves swapped to a new rule), so this is not a fully independent check either.

## Addendum 2: group 3 repeated with noise model D (rules: `MONTE_CARLO_RULES.md` Addendum 2; code `monteCarlo(Group=3, NoiseVersion="D")`, `noiseModelD.m`, `monteCarloD.m`; tables `results/monte_carlo_D_*.csv`)
Same 3,334 event runs, seeds, devices, detectors and thresholds rule (Addendum 1); groups 1 and 2 were not repeated (the script checks that their results are identical in the two analyses). 0 runs failed. Old group 3 = **model A** (61 windows, 13 recordings, no padding); new = **model D** (padded, 26 windows without hidden activity, 10 recordings).
**What changed in the model.** Model A: mean noisy fraction 0.0075, noisy ratio 5.9, 13 recordings. Model D: noisy fraction **0.0038**, noisy ratio 5.5, 10 recordings; **7 of the 10 recordings have no noisy channel at all** (fractions 0 0 0 0 0 0.013 0.025 0 0 0.001), so 7 of 10 draws of `simulate` give a recording without noisy channels. The hidden-activity windows were the ones that held most of the "noisy channels" (unlabelled real activity counted as noise, a limit stated in the help of `noiseFromRecording`). The spectrum shape changed by 4.3 dB rms. The simulation score of a quiet recording fell (median background score of device 1: default 6.9 to 4.6, B+R 8.1 to 5.2), the event scores fell less (median B+R score 27 to 18), and the thresholds fell more.
**Check for a mistake (before reporting).** Same run table, seeds and detectors (checked: run, seed and strength identical, groups 1 and 2 identical); the false alarms on the CHECK halves are still 1-7 % (below); the change appears in every strength bin, distance bin, device and type, in the direction expected from a quieter model. The one cell that needs a comment: with model A the device-3 threshold gave only 1.1 % false alarms (a conservative threshold), with D 6.0-6.6 %; so part of D's higher rate on device 3 is a threshold that sits nearer 5 %. I found no error. **The number moves a lot because the old model contained activity that was not noise.**

False alarms on the CHECK halves (350 runs per cell, target 5 %), default / B+R:
| device | model A | model D |
|---|---|---|
| 1 | 6.3 % / 6.6 % | 6.0 % / 6.0 % |
| 2 | 4.0 % / 4.0 % | 4.0 % / 3.4 % |
| 3 | 1.1 % / 1.1 % | 6.0 % / 6.6 % |
(all intervals contain 5 % except device 3 of model A.)

### Group 3, model A against model D, paired by run (3,334 runs; correct = detected and within the position limit; 95 % Wilson intervals; change = D - A with exact paired interval)
| | default A | default D | B+R A | B+R D | change B+R |
|---|---|---|---|---|---|
| all | 10.9 [9.9-12.0] | 27.7 [26.3-29.3] | 13.0 [11.9-14.2] | 31.7 [30.2-33.3] | +18.7 [18.3-19.0] |
| strength 0.02-0.054 | 0.3 | 1.0 | 0.3 | 1.1 | +0.8 |
| 0.054-0.15 | 0.8 | 2.4 | 1.1 | 4.1 | +2.9 |
| 0.15-0.40 | 2.2 | 13.8 | 4.0 | 20.8 | +16.8 |
| 0.40-1.1 | 11.9 | 42.7 | 16.8 | 51.1 | +34.3 |
| 1.1-3.0 | 38.3 | 76.5 | 41.6 | 79.4 | +37.8 |
| distance 0-5 km | 27.5 | 48.2 | 33.6 | 53.2 | +19.6 |
| 5-10 | 18.6 | 37.3 | 21.9 | 42.9 | +21.0 |
| 10-15 | 10.5 | 33.2 | 11.2 | 38.6 | +27.4 |
| 15-20 | 4.3 | 27.4 | 6.8 | 29.9 | +23.1 |
| 20-25 | 2.7 | 12.2 | 2.5 | 15.6 | +13.1 |
| 25-30 | 1.1 | 7.4 | 0.9 | 9.2 | +8.3 |
| device 1 | 18.3 | 35.7 | 21.8 | 41.4 | +19.6 |
| device 2 | 4.9 | 19.3 | 6.5 | 23.4 | +16.9 |
| device 3 | 9.7 | 28.5 | 10.8 | 30.6 | +19.8 |
By type (B+R, A to D, the eight types in the order walking, running, digging, climbing, vehicle, moving walking, moving running, moving vehicle): 8.3 to 25.0, 13.5 to 34.8, 11.2 to 33.5, 7.7 to 23.2, 10.9 to 28.0, 9.4 to 22.9, 14.0 to 35.3, 29.7 to 51.4. All intervals of the change exclude 0 except the weakest strength bin (0.02-0.054: change +0.8 [-0.2 to +1.3]); the full table with intervals is `results/monte_carlo_D_group3.csv`.

### Every other number that depends on the measured noise model: old and new
| number | old (model A) | new (model D) |
|---|---|---|
| correct rate, all 10,002 runs, default | 17.5 [16.8-18.3] | 23.1 [22.3-24.0] |
| correct rate, all 10,002 runs, B+R | 21.5 [20.7-22.3] | 27.8 [26.9-28.7] |
| paired B+R minus default, all runs | +4.0 [3.8-4.1] points | +4.6 [4.5-4.7] points |
| paired B+R minus default, group 3 only | +2.1 points | +4.0 points |
| strongest fifth of runs (all groups, strength >= 80th percentile), default / B+R | 50.9 / 57.0 | 63.7 / 69.7 |
| variance share (eta squared), B+R: strength / group / distance / type / device | 0.26 / 0.14 / 0.063 / 0.047 / 0.008 | 0.33 / 0.10 / 0.068 / 0.046 / 0.008 |
| spread of the rate over the factor, B+R: strength / group | 0.56 / 0.35 | 0.69 / 0.35 |
| channel-baseline study, measured noise condition: B+Base / v0+Base | 96.3 / 94.4 % | 98.4 / 97.7 % |
| same condition, best detector without baseline | AB 61.4 [58.6-64.1] % | B 67.3 [64.6-69.9] % |
| same condition, baseline made BEFORE use (old baseline) B+BaseOld / v0+BaseOld | 59.3 / 54.1 % | 78.4 / 74.3 % |
| simulated against real detector score (leave-one-recording-out, `noiseModelLooD.m`, median over 78 simulated windows against real held-out windows) | simulated 32.0 against real 10.4 (all 61), 6.9 (26 without hidden activity) | simulated 29.2 against real 8.8 (all), 6.7 (without hidden activity) |
**Conclusions that stay:** the ranking of the factors (strength, then noise condition, then distance, then type, then device); the paired advantage of B+R over default is small and positive in every group; the channel baseline made before use helps in the measured-noise condition (now more clearly). **Conclusions that change:** the detection rates of group 3 (about 2.4 times higher); "measured model is 2-3 times harsher than ..." statements; the simulated detector scores are still about **3-4 times the real ones** (29-32 against 7-9): the noise model did not close that gap, so the claim "real ≈ 3x simulated" in the old numbers must not be turned into "the simulation is realistic"; the old gap was not caused by edge effects or hidden activity in the estimation windows.
Limits: model D rests on 26 windows of 10 recordings; recordings with one window count as much as those with five (each recording counts once); 7 of 10 recordings have no noisy channel, so the noisy-channel part of the model is a few numbers (0.013, 0.025, 0.001); group 3 still differs from groups 1 and 2 in rate and spacing.
