# Rules for the Monte Carlo of about 10,000 event runs (written BEFORE the run)

Separate from the gates and from the large study (`LARGE_STUDY_RULES.md`, unchanged). Nothing in the library changes. The detector is frozen: the two detectors are the default `dasim.detect`
and "B+R" (`BlockSeconds=0.5, Pool="max"`, robust threshold), exactly as in the large study; no tuning on any data.

## What is random in every run (private random stream per run, master seed 2026)
* event: one of 8 types (static walking, running, digging, climbing, vehicle; moving walking, running, vehicle; i.e. static or moving is part of the type; moving speed uniform in `dasim.internal.speedRange`, direction +-1);
* position: uniform in 50-350 m of the 400 m window (for a moving event: its position at mid-recording);
* strength: `Coupling` log-uniform between 0.02 and 3;
* distance of the window from the device (`StartDistance`): uniform between 0 and 30 km (round-trip loss of the device's own attenuation: 0.2, 0.2 and 0.35 dB/km);
* natural variation: the waveform parameters, the fibre and the noise follow from the run's own seed (streams Seed .. Seed+5 of `dasim.simulate`);
* device: one of the 3 devices of the large study (400 m, gauge 10 / 10 / 20 m, position limits 20 / 15 / 30 m), uniformly at random.
## Three equal groups (3334 runs each = 10,002 runs)
1. clean: no noisy channels (pulse rate 2000 Hz as in the large study);
2. assumed noisy channels: `NoisyChannels = struct(Fraction=0.05, Boost=10)` ([ASSUMED], 2000 Hz);
3. measured noise model: `dasim.noiseFromRecording` estimated from ALL the quiet windows of the 13 Brno dev recordings (grouped by recording; the locked recordings are not read), used with `NoiseModel=nm`.
   The model was measured at 500 Hz and 1.0209523 m, and AdaptNoise to another rate or spacing is LOCKED (it failed its check, `NOISE_MODEL_RESULTS.md`). So group 3 uses **matching devices**: the same three devices
   with `PulseRate=500` and `ChannelSpacing=1.0209523` (everything else of the device unchanged). **This is a difference between group 3 and groups 1 and 2** (rate and spacing), stated in every table: a difference between group 3 and the
   others can come from the noise model or from the device; the study does not separate them. The model's level is not used (the unit is unknown): the noise level is the device's own; only the spectrum shape and the noisy channels come from the data.
## Seeds and thresholds
* every run has its own seed, spaced by 10: events 300,000,000 + 10 i; background for the thresholds 500,000,000 + 10 i; background for the false-alarm test 700,000,000 + 10 i (disjoint ranges, no overlap with earlier studies).
* The received power depends on the distance, so a threshold is made for 7 distances (0, 5, 10, 15, 20, 25, 30 km) for each device and group: 60 background-only runs per distance (calibration) and 40 NEW background runs per distance (false-alarm test), same Duration (4 s), same options.
  Default detector: the k-th smallest score, k = ceil((n+1)(1-0.05)); B+R: `dasim.internal.robustThreshold(scores, 0.05)`. The threshold of a run at distance d is interpolated linearly in log(threshold) between the two neighbouring distances.
  Target false-alarm rate 5 % per recording. 5 % false-alarm rates are reported per device, group and detector with Wilson intervals (280 test runs each).
## What is counted
Detected: score > threshold. Correct: detected and the distance to the true path (`dasim.comparePath`) within the device limit. Wrong position: detected, outside. Missed: not detected.
Position error: distance to the true path of the detections (median, 95th percentile, maximum; bootstrap 95 % intervals for median and 95th percentile, 1000 resamples).
## Reported
Detection rate (correct) with 95 % Wilson intervals against strength (5 log-spaced bins 0.02-3) and against distance (6 bins of 5 km), per group and detector, and the position error against strength and distance.
Which factor matters most: for every factor (type, device, group, strength bin, distance bin, position bin) the share of the variance of "correct" explained by it (eta squared of the factor alone) and the spread (largest minus smallest rate over its levels).
These are marginal effects of random factors that may be correlated by chance; no causal claim.
## Time
Estimated from a small trial; blocks (device x group) run in separate MATLAB processes, each saving progress and resuming; if the estimate is above 6 hours the runs are reduced and the report says so.
## Limits
Simulated data only; 400 m window; the noisy-channel values are assumed; "strength" is an amplitude factor, not a measured SNR; the distance acts only through the round-trip loss; group 3 differs in rate and spacing.

## Addendum 1 (written before the fair re-analysis; no new event runs, no detector change)
Fault found: the B+R robust threshold gave 8-17 % false alarms against the 5 % target, so B+R and default rates were not comparable.
Re-analysis from the SAVED scores only (events: `scoreDefault`, `scoreB`; background: `bgCal` 60 and `bgTest` 40 runs per distance, device and group; nothing is simulated again):
* the 100 background runs of every distance, device, group and detector are split in two halves by index: odd = SET half (50 runs), even = CHECK half (50 runs; seeds are different between halves, all spaced by 10);
* BOTH detectors use the same rule: threshold = k-th smallest of the SET half, k = ceil((n+1)(1-0.05)) = 49 of 50, per distance (0..30 km), interpolated in log between distances as before. No robust rule for either;
* false-alarm check: exceedances of the CHECK half (350 runs per device, group and detector), Wilson interval; target 5 %. If a cell is outside the interval of 5 % it is reported, not corrected;
* then the detection rates of ALL event runs are recomputed with these thresholds (old tables kept side by side), with 95 % Wilson intervals; paired difference B+R minus default (same runs) with a McNemar-type exact interval is reported;
* if the advantage of B+R disappears, that is the result.

## Addendum 2 (written BEFORE the repeat of group 3; decided by the authors before any new result was known)
Only **group 3** is repeated, with **noise model D** (mirror-padded band-pass, EdgePad=true, and without the quiet windows that have hidden activity, `HIDDEN_RESULTS.md`, `EDGE_RESULTS.md`). The old group 3 is kept and called **model A**. Groups 1 and 2 are not touched and not repeated.
* Same 3,334 event runs (same `buildRuns`: master seed 2026, same types, positions, strengths, distances, speeds, devices, seeds 300,000,000 + 10 i), the same three devices (500 Hz and 1.0209523 m in group 3), the same two detectors (default and B+R, unchanged), the same background runs
  (seeds 500,000,000 + ... and 700,000,000 + ..., 60 + 40 per distance) and the same threshold rule as Addendum 1 (SET half odd runs, CHECK half even runs, k = ceil((n+1)(1-0.05)), log-interpolated between the 7 distances). Only the noise model differs. Code: `monteCarlo(Group=3, NoiseVersion="D")` -> `tempdir/monte_carlo_D`; model: `noiseModelD.m`. The old blocks `tempdir/monte_carlo/block_d*_g3.mat` stay as they are.
* **How the recordings are weighted.** `noiseFromRecording(..., Group=recording)`: each recording is one group and counts once (noisy fraction and noisy ratio per recording, normalised spectrum shape per recording, level per recording; the model takes the median over recordings and draws one recording's fraction and ratio at random in `simulate`).
  With hidden-activity windows removed, 26 of the 61 windows are left, in 10 of the 13 recordings (windows per recording 5, 1, 2, 5, 1, 3, 5, 2, 1, 1). A recording with 5 windows does not count more than one with 1 window, so the recordings with one window count as much as the others and are noisy estimates. 3 recordings have no window left and drop out. The set of 13 recordings is the same as for model A (it includes recordings that Part B uses as final recordings; the simulation is not scored on them).
* Paired by run: for every run the old (A) and the new (D) result are compared. Reported: rates of both detectors for A and D with Wilson intervals, by strength, distance, device and type; false alarms on the CHECK halves; the change D minus A with an exact paired interval (McNemar-type, as in Addendum 1).
* Every other number that uses the measured noise model is repeated with model D and listed old against new in one table: overall rates of all 10,002 runs, McNemar tests, variance shares (eta squared) from the fair thresholds, the rate of the strongest fifth, the channel-baseline study with measured noise (`baselineStudy.m`), the comparison of real and simulated detector scores (`noiseModelBrno.m` / `NOISE_MODEL_RESULTS.md`).
* If a number moves a lot, a mistake is looked for first (same seeds, same code path), and then it is reported as it is. The new numbers go into the paper whatever they are.
