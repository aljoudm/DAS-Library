# Rules for the large simulated study (written BEFORE the run)

Separate from the 180-run static gate and the 162-run moving gate (both unchanged: 12 or 6 seeds, one position, 200 m). Nothing in the library changes for this study.
The detector is frozen: no method or tuning on the Brno data; the two detectors are the default `dasim.detect` and the option "B+R" (`BlockSeconds=0.5, Pool="max"` with the robust threshold).

## Design
- Devices: the 3 devices of the gates (400 m fibre, 2000 Hz; gauge 10 / 10 / 20 m; position limits 20 / 15 / 30 m). Duration 4 s for every run (events and background).
- Events (8): static walking, running, digging, climbing, vehicle; moving walking, running, vehicle (speed uniform in `dasim.internal.speedRange`, direction +-1 at random).
- Position: RANDOM, uniform in 50-350 m (for a moving event: its position at mid-recording), from a private random stream per run.
- Strength: `Coupling` = 0.02, 0.05, 0.1, 0.3, 1 (the amplitude factor of `dasim.event`; 1 = the default amplitude). Weak to strong; no other setting changes.
- Noisy channels: off and on (`NoisyChannels = struct(Fraction=0.05, Boost=10)`, [ASSUMED], not fitted).
- Runs: 10 per case (event x device x strength x noise = 8 x 3 x 5 x 2 = 240 cases) = 2400 event runs. If the first block would project to more than 5 hours, the runs per case are reduced and the report says so.
- Seeds: every run has its own seed, spaced by 10 (neighbouring runs never share a random stream, and the streams Seed .. Seed+4 of different runs never overlap).
  Event runs 100000 + 10 i; background for the thresholds 5 000 000 + 10 i; background for the false-alarm test 9 000 000 + 10 i. The three ranges are disjoint.

## Thresholds
- For each device and noise state: 200 background-only runs (calibration seeds, same Duration, same noise state, same detector options). Target false-alarm rate 5 % per recording.
- Default detector: the k-th smallest score, k = ceil((n+1)(1-0.05)) (the rule of `dasim.calibrateThreshold`). B+R: exp(median(ln s) + 1.645 x 1.4826 MAD(ln s)) (`dasim.internal.robustThreshold`).
- False alarms: 200 NEW background runs per device and noise state (test seeds, never used for thresholds), fraction above the threshold, 95 % Wilson interval.

## What is counted (per run, per detector)
- Detected: score > threshold. Correct: detected AND distance from the detected position to the true path (`dasim.comparePath`, DistanceToPath; for a static event the ordinary error) <= the device limit.
  Wrong position: detected, distance > limit. Missed: score <= threshold.
- Position error: distance to the true path, over all runs of a case whose score is above the threshold (position error of a detection); also given over all runs. Median, 95th percentile and maximum;
  intervals for median and 95th percentile by bootstrap (1000 resamples, private stream).
- Detection rate = correct / runs, 95 % Wilson interval, per event x strength x noise (devices pooled and per device).
- "Where it starts to fail": for each event, detector and noise state, the weakest strength from which the detection rate is at least 90 % at that level and at every stronger one (devices pooled); "none" if not even Coupling 1 reaches 90 %.
  If a case is below 90 % at Coupling 1, that is reported as a failure of the detector or the event at its default amplitude, not hidden.

## Output
`validation/results/large_study_runs.csv` (one row per run and detector), `large_study_background.csv`, `large_study_summary_*.csv`, figures at 300 dpi in `validation/figures/`
(detection rate against strength per event; position error per device). Progress is saved after every device/noise block (`tempdir`), the study resumes where it stopped.

## Limits
Simulated data only; one fibre length; the noisy-channel values are assumed; "strength" is the amplitude factor, not a measured SNR (the receiver noise differs between devices); the 5 % false-alarm target is per 4-s recording;
moving-event positions are scored against the path, not against a time.
