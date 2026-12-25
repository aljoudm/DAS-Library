# Rules for the detector options for real recordings (written BEFORE any run)

Baseline: `DETECTOR_RULES.md`, `DETECTOR_RESULTS.md` and `results/detector_*.csv` (4 of 55 events detected). They are never overwritten; the new results go to `results/detector_v2_*.csv`.
The default of `dasim.detect` and `dasim.calibrateThreshold` does not change; everything below is an option, off by default.

## Roles of the data
- **Choosing** uses the `dev` recordings only (window scores, thresholds, selection). Nothing from the `locked` ones (walking_2023-04-17T121933, fence_2023-04-17T123117,
  auto4_2023-06-06T144655, and the odd running curves) is looked at while choosing.
- The locked recordings were seen in earlier work, so they are run **once, at the end**, with the chosen variant and the baseline, and called a **check, not an independent test**.
  No second round, no change after that run.
- The windows (8 s x 300 channels, event windows and quiet windows) are the same as in `DETECTOR_RULES.md`.

## What is tried (all fixed here, none tuned)
Scores (options of `dasim.detect`; the band-passed signal and Smooth 5 / EdgeChannels 8 are the same as before):
- **v0** baseline: mean square over the 8 s per channel; score = max of the 5-channel moving mean / median over channels.
- **A** per-channel normalisation: block energies e(c,k) on blocks of 0.5 s; background b(c) = median over k of e(c,k) (floored at 1 % of the median over channels of b, [ASSUMED], so a dead channel cannot divide by ~0);
  map(c) = mean over k of e(c,k) / b(c); score = max of the smoothed map / median over channels of the map. (Hides an event that fills the whole window: tested in simulation, below.)
- **B** short windows: map_k(c) = e(c,k) (no normalisation); per block s_k = max of the smoothed map_k / median over channels; score = max over k; position = the maximum of the best block.
- **AB** both: map_k(c) = e(c,k) / b(c), then as B.
Block length 0.5 s is fixed in advance (inside "0.5 to 1 s"; not chosen from the data).

Thresholds (two rules, both from quiet windows only, target 5 % per 8-s window, never from the recording they are applied to):
- **Q** (baseline rule): the k-th smallest quiet score of the other recordings, k = ceil((n+1)(1-0.05)).
- **R** (robust rule): threshold = exp( m + z s ) with m = median of ln(quiet scores), s = 1.4826 x MAD of ln(quiet scores), z = 1.645 (the one-sided 95 % point of a normal distribution), over the quiet windows of the other recordings.
  Every quiet window is kept: no window is removed by hand or by an outlier rule.
8 combinations: {v0, A, B, AB} x {Q, R}. "a", "b", "c" of the task are: A with Q, B with Q, v0 with R; "combined" is AB with R.

## Choosing (dev only)
Quiet pool and thresholds: dev quiet windows of the other dev recordings. Events: the dev event windows (36). Scoring as before: correct = score > threshold and the distance of the detected position to the
nearest labelled path point <= 10 m; wrong position; miss; false alarm on the dev quiet windows; AUC (probability that an event window outscores a quiet window, ties half).
The chosen variant = the one with the most correct detections among those whose dev false-alarm rate is at most 10 % (twice the target; a rate cannot be set exactly on so few windows).
Ties: fewer false alarms, then the simpler variant (v0 < A < B < AB; Q < R). If none has more correct detections than the baseline (v0, Q) on dev, **nothing improved: the report says so and the work on the detector stops.**

## The check on the locked recordings (once)
Thresholds from all dev quiet windows (one threshold for each variant). Events: the locked event windows; quiet windows: the locked quiet windows. Baseline and chosen variant, same scoring.
The numbers dev + locked are added to compare with the 4 of 55 of the baseline study; the two protocols differ (leave-one-recording-out against a fixed dev pool), which is stated.

## Simulation checks of the chosen option
1. The default (no option) gives identical scores and positions to before (tests and the old 180-run and 162-run gates unchanged, exactly the same numbers).
2. Both gates rerun with the option; any loss reported as it is (no change of the rule: within the limit in at least 95 % of the runs, every event score above the highest background score, same options).
3. Whole-window event (stationary): a custom 50 Hz sine over the whole 4 s recording, and the static vehicle, 3 devices x 6 seeds: score of the event against the highest background score of the same options, with v0, A, AB.
4. Noisy channels (new simulator option, off by default, values [ASSUMED]: 5 % of the channels with 10 times the receiver noise amplitude, positions from a separate random stream): v0 against the chosen variant on simulated recordings with one walking event.
   Not fitted to the real recordings, and in particular not to the locked ones.

## Limits
Few events per class (dev 36); the choice among 8 combinations on 36 events overfits a little; the intervals are wide. Same limits as before for the labels, the interrogator and the quiet windows.
