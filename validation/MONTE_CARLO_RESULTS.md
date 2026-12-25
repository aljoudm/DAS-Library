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
