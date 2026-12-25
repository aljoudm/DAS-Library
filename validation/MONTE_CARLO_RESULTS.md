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
