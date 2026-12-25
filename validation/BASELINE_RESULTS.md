# Channel baseline: results (rules: `BASELINE_RULES.md`, written before any run; one attempt, no second version)

Library: `dasim.channelBaseline(quietRecordings)`, `dasim.detect(out, Baseline=base)` (off by default; default results identical, tested), `dasim.simulate(..., SiteSeed=...)` (off by default; same fibre and noisy channels, other noise).
Scripts: `baselineStudy.m` (simulation, 3 MATLAB processes, about 1.2 h), `baselineStudyReport.m`, `baselineBrno.m`. Tables: `results/baseline_study_*.csv`, `results/baseline_brno_*.csv`. Figures: `figures/baseline_study_rates.png`, `figures/baseline_study_strength.png`.

## 1. Simulation (3 devices x 3 conditions x 40 sites; 3600 event runs; thresholds at 5 % false alarms for EVERY detector)
Per cell: 3 quiet recordings per site for the baseline, 160 background runs for the threshold, 160 NEW background runs for the false-alarm check, 400 event runs (type random among a 100 Hz tone that fills the whole 4 s recording, walking, running, digging, climbing; strength 0.05-3; position 50-350 m; distance 0 km).
Seeds: sites 1.1e9, baseline 1.3e9, threshold 1.5e9, check 1.7e9, events 1.9e9 (+10 i), disjoint.
**False alarms on the check runs (cells of 160 runs): 0.6-10.0 %** for all detectors (`baseline_study_falsealarms.csv`); the baseline detectors are above 5 % in three cells (v0+Base 8.8 % [5.3-14.2] device 3 noisy channels; B+Base 10.0 % [6.2-15.6] device 1 model, 9.4 % [5.8-14.9] device 3 noisy channels; 7.5 % [4.3-12.7] device 3 clean), i.e. their detection rates are a little flattered in those cells; all other cells are within the interval of 5 % or below it.
Correct-detection rate, % of 1200 event runs per condition (3 devices pooled), 95 % Wilson interval:
| condition | v0 | A | B | AB | **v0+Base** | **B+Base** | v0+BaseOld | B+BaseOld |
|---|---|---|---|---|---|---|---|---|
| clean | 74.8 [72.2-77.1] | 48.2 [45.3-51.0] | 80.2 [77.8-82.3] | 64.0 [61.2-66.7] | **99.8 [99.3-99.9]** | **99.6 [99.0-99.8]** | - | - |
| assumed noisy channels | 19.8 [17.7-22.2] | 48.0 [45.2-50.8] | 25.3 [23.0-27.9] | 61.0 [58.2-63.7] | **75.8 [73.3-78.2]** | **80.5 [78.2-82.6]** | 40.9 [38.2-43.7] | 46.4 [43.6-49.2] |
| measured noise model | 42.2 [39.4-45.0] | 48.3 [45.5-51.2] | 46.7 [43.9-49.5] | 61.4 [58.6-64.1] | **94.4 [93.0-95.6]** | **96.3 [95.0-97.2]** | 54.1 [51.3-56.9] | 59.3 [56.4-62.0] |
Criterion fixed beforehand (lower bound of the baseline detector above the upper bound of the best detector without baseline in the same condition): **the baseline helps in all three conditions** (clean: best without = B 80.2 [77.8-82.3]; noisy channels and model: best without = AB 61.0 [58.2-63.7] and 61.4 [58.6-64.1]).
**Out-of-date baseline** (half of the noisy channels recorded before they became noisy): v0+BaseOld 40.9 and B+BaseOld 46.4 % with noisy channels, 54.1 and 59.3 % with the model: **below the best detector without baseline (AB 61 %)** in three of four cases (the fourth, B+BaseOld with the model, 59.3 [56.4-62.0] against 61.4 [58.6-64.1], no clear difference), but well above v0 (19.8 and 42.2 %). A baseline must be renewed when the noisy channels change; it loses most of its gain otherwise.
By event: the whole-recording tone, the case where `Normalize` fails: A 0.0-0.9 %, AB 0.0-1.3 % (hidden, as in `DETECTOR_V2_RESULTS.md`); v0 89.7 / 34.9 / 59.0 %; **baseline 100.0 / 88.8 / 99.1 % (v0+Base)**. The other four types: v0 71.0 / 16.2 / 38.1, v0+Base 99.7 / 72.7 / 93.3 %.
By strength (`baseline_study_rates.csv`, bins 0.05-0.14, 0.14-0.39, 0.39-1.1, 1.1-3): in the weakest bin v0+Base 99.0 / 30.8 / 78.7 % against v0 24.6 / 0.7 / 1.1 %; in the two strongest bins of the clean condition v0, B and both baseline detectors are at 100 % (A and AB are not: 50-69 %).
Why so large in the clean condition: the simulated fibre scatters the channel level by fading (channels with a very low backscatter amplitude carry large phase noise); the baseline divides that spread out. A real fibre also has such channels, but the simulator has no slow drift of the channel levels between the baseline and the use: **the simulated baseline is exactly as fresh as it can be, so these rates are an upper limit.**

## 2. Brno recordings (dev; the locked part once). A check, not an independent test: third detector study on the same data, the locked recordings were seen before.
Rule (fixed beforehand): the baseline of a window = the latest (up to 3) quiet 8 s pieces of the same 300 channels in the same recording ending at least 1 s before the window; no piece -> the window is left out of ALL detectors.
**Almost every event window has no such piece**: the annotated events cover most of these short recordings (21-117 s) and the windows are centred on the events. Left out (`baseline_brno_left_out.csv`):
| | events left out / total | quiet windows left out / total |
|---|---|---|
| dev | 26 / 31 (walking 6/6, running 5/5, fence 2/2, construction 2/2, vehicle 11/16) | 20 / 61 |
| locked | **24 / 24** (walking 5/5, running 5/5, vehicle 2/2, fence 12/12) | 6 / 15 |
Walking, running, fence and construction therefore cannot be tested at all, **walking included (0 of 11 left)**.
Remaining windows, same for all six detectors, quantile rule Q (5 %), dev leave-one-recording-out: 5 vehicle events, 41 quiet windows:
| detector | correct (of 5) | wrong position | missed | AUC | false alarms on 41 quiet windows |
|---|---|---|---|---|---|
| v0 | 3 | 0 | 2 | 0.907 | 1 (2.4 % [0.4-12.6]) |
| A / AB | 2 / 2 | 1 / 1 | 2 / 2 | 0.917 / 0.941 | 1 |
| B | 3 | 0 | 2 | 0.927 | 1 |
| v0+Base | 3 | 0 | 2 | 0.946 | 1 |
| B+Base | 3 | 0 | 2 | 0.966 | 1 |
Locked, run once: 0 event windows remain; on the 9 remaining quiet windows v0 and B: 2/9 false alarms, A, AB, v0+Base, B+Base: 0/9 (interval 0-30 %). No statement about detection is possible.
**Result on real recordings: not testable with this rule and these recordings; no difference visible (3 of 5 for v0 and for the baseline detectors; the AUC is higher with the baseline, on 5 events).** Not claimed: that the baseline or the detector works on real recordings.
Untested idea (not done, a second version would be needed): a baseline from an earlier recording of the same cable instead of the same recording; the dataset has recordings of the same day on the same fibre, but the same channels at another time may differ.

## 3. Doubts
* Simulation only for the effect; the real-data check has 5 events (vehicle only).
* The "out-of-date" baseline is made by replacing values for half of the noisy channels, not by a second physical change; no drift of the clean channels is simulated.
* The noisy-channel and the model conditions use assumed or Brno-dev-derived values; 40 sites per cell; thresholds from 160 runs per cell (5 % quantile uncertain by a few points, see the false-alarm table).
* The baseline needs recordings of the same site, the same device settings, and a quiet fibre: a baseline with a loud event inside would hide that channel.
