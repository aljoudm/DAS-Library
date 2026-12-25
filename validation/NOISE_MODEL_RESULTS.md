# Noise model from real quiet recordings: results (rules: NOISE_MODEL_RULES.md, written before the run)

Data: quiet windows (300 channels, 8 s, 500 Hz, unit unknown) of the dev recordings of the Brno dataset only; 13 recordings, 61 windows.
Split 1: recordings 1, 3, 5... estimate (7 recordings, 34 windows), 2, 4, 6... held out (6 recordings, 27 windows). Split 2: swapped (6 recordings, 27 windows estimate;
7 recordings, 34 windows held out). 30 simulated windows per column (seeds 1000, 1010, ...), device of the recordings (spacing 1.0209523 m, 500 Hz, resolution 2 m,
gauge 10 m as a [SIM SETTING]). All numbers are unit-free. The locked recordings were not read.

## Version 1 (copy the whole measured spread of the channel level), split 1, as run first
Level of every channel / median over channels (8-200 Hz), quantiles over all channels of all windows:

| | q5 | q25 | q50 | q75 | q95 | q99 | max |
|---|---|---|---|---|---|---|---|
| real held-out | 0.54 | 0.73 | 1.00 | 1.42 | 2.33 | 3.92 | 14.5 |
| simulated, white noise (default) | 0.57 | 0.78 | 1.00 | 1.33 | 2.34 | 4.47 | 21.4 |
| simulated, model v1 | 0.44 | 0.69 | 1.00 | 1.60 | 5.84 | 17.1 | 31.3 |

Spectrum shape, rms difference to the real held-out windows up to 200 Hz: white 4.29 dB, model v1 2.00 dB. Detector score (default detector, median / 90th percentile / max):
real 9.0 / 34 / 51; white 10.6 / 37 / 157; model v1 136 / 260 / 347.
**v1 did not agree** (level spread too wide, scores 15 times too high). Cause: the simulated fibre already produces the ordinary spread of the level (fading of
the backscatter): the white simulation alone matches the real spread at every quantile within 1.5 (ratio 0.94-1.14, 1.47 at the maximum). Copying the spread counted it twice.

## Version 2 (only the fixed noisy channels and the spectrum shape), judged on split 2
The design was changed after seeing split 1 (stated in the rules before the run), so split 2 is the judgement and split 1 is shown as seen.

Split 2 (held out: 7 recordings, 34 windows; model from the other 6; noisy fraction 0.008):

| | q5 | q25 | q50 | q75 | q95 | q99 | max |
|---|---|---|---|---|---|---|---|
| real held-out | 0.52 | 0.73 | 1.00 | 1.42 | 2.72 | 5.90 | 35.3 |
| simulated, white (default) | 0.57 | 0.78 | 1.00 | 1.33 | 2.34 | 4.47 | 21.4 |
| simulated, model v2 | 0.56 | 0.78 | 1.00 | 1.35 | 2.61 | 6.02 | 25.5 |

* Spread of the level: model/real = 0.72-1.09 at every quantile, so within the factor 1.5 of the rules: **close**. White/real = 0.61-1.11.
* Spectrum shape: rms difference 1.56 dB for the model against 5.54 dB for white noise (limit 2 dB): **close**.
* Detector score (median / p90 / max): real 11.0 / 50 / 694; white 10.6 / 37 / 157; model 21.5 / 88 / 127. **Not matched**: the model's median and 90th percentile
  are about 2 times those of the real windows, while the white noise default is closer at the median (11 against 10.6). The maximum of the real windows (694) comes from
  one window and is not reproduced by either simulation.

Split 1 with the same version 2 (seen before; noisy fraction 0.027): spread q95 4.45 and q99 13.8 against real 2.33 and 3.92 (not close at the upper quantiles), spectrum 2.01 dB,
scores 94 / 181 / 480 against real 9.0 / 34 / 51.

## What this says
* Spectrum shape: the model reproduces it (1.6-2.0 dB on both splits); white receiver noise does not (4.3-5.5 dB), because real quiet recordings are not white.
* Fixed noisy channels: whether they help depends on the split. Pooled over recordings the fraction is 0.8 % (split 2) or 2.7 % (split 1). Noisy channels belong to
  particular recordings or fibre sections, and the pooled model puts them into every simulated window; on split 1 that makes the simulated scores much larger
  than the real ones. This is limit (6) in the help of `dasim.noiseFromRecording`; it was found here, not designed in.
* The level of the noise in the detector band is not matched in absolute terms: the unit of the Brno data is unknown, so MatchLevel was not used.
* The detector was not changed and no threshold was tuned on any of this.
* What the model cannot separate (receiver noise, laser noise, wind, far traffic, unlabelled activity): the list in the help of `dasim.noiseFromRecording`. The quiet windows
  were chosen by the labels (no labelled curve within 100 channels and 10 rows), so unlabelled activity is in them.

Files: `results/noise_model_v1_{spread,scores,spectrum}.csv`, `results/noise_model_v2_split1_*.csv`, `results/noise_model_v2_split2_*.csv` (spread, scores, spectrum).
Script: `validation/noiseModelBrno.m` (needs the window cache of `detectorStudyV2`, see README of this folder).
Version 1 cannot be rerun with the current library (the model was changed); its numbers above are those of the first run and `noise_model_v1_*.csv`.

## Version 3 (noisy channels found inside each recording, one fraction and ratio per recording), leave-one-recording-out on the dev recordings
Rules: addendum 2 of `NOISE_MODEL_RULES.md`. **Not an independent validation**: splits 1 and 2 above were seen before this version was written. 13 folds (model from 12 recordings, windows of the
13th are the real held-out windows; all 61 real windows are covered once), 6 simulated windows per fold (78), 30 white windows. Locked recordings not read.
Fault corrected: version 2 pooled the channel rms of all recordings before removing each recording's own level (a louder recording could have ordinary channels counted as "noisy").
Permanent test: `tests/test_import_noise.m` (8 recordings without noisy channels, one 10 times louder: noisy fraction < 1 %).

| level of channel / median of its window | q5 | q25 | q50 | q75 | q95 | q99 | max |
|---|---|---|---|---|---|---|---|
| real held-out | 0.53 | 0.73 | 1.00 | 1.42 | 2.53 | 5.13 | 35.3 |
| simulated white (default) | 0.57 | 0.78 | 1.00 | 1.33 | 2.34 | 4.47 | 21.4 |
| simulated model v3 | 0.58 | 0.79 | 1.00 | 1.35 | 2.60 | 7.91 | 37.0 |

* Spread: model/real 0.95-1.09 up to q95, **1.54 at q99** (limit 1.5: just outside), 1.05 at the maximum. Verdict: close except q99, which is 1.54 against 1.5.
* Spectrum shape: rms difference 1.42 dB for the model (white noise: 4.93 dB). **Close.**
* Detector score (median / p90 / max): real 10.4 / 42 / 694; white 10.6 / 37 / 157; **model 34.8 / 149 / 280**. **Still too high** (3 times at the median).
  The fault of version 2 does not explain the high scores. Noisy fraction of the 13 models: 0.6-0.8 % (v2 had 0.8-2.7 %), so the pooled-level fault was real but small here.
* Diagnosis only, no new version (`noiseModelDiagnose.m`, 30 windows per case, model from all 13 dev recordings): median / p90 of the score: white 8.8 / 57; spectrum colouring alone 11.6 / 88;
  noisy channels alone 14.1 / 87; both 17.7 / 194. Both parts raise the score: the model puts noisy channels (fraction measured on the pooled recordings, ratio about the measured one) into
  most simulated windows, and the colouring puts more energy at low frequency inside the detector band. The real windows score like white noise.
  So the model reproduces the spectrum and the spread of the level, and not the detector score; use it where the spectrum matters, not to estimate false alarms. As instructed, nothing more was tried.

## AdaptNoise: a slower device and a coarser device (addendum 3 of the rules, written before the run)
Same leave-one-recording-out machinery (13 folds, model from 12 recordings measured at 500 Hz and 1.0209523 m; 78 simulated windows, 30 white windows; dev recordings only). Limits: spread within 1.5 at every quantile q5-max,
spectrum shape within 2 dB. Detector scores are reported, not judged. `noiseModelLoo.m`, files `results/noise_model_v3_loo_{slow,slowfold,coarse}_*.csv` (the base case is `noise_model_v3_loo_*.csv`).

| case | spread model/real, worst quantile | spectrum rms difference (model; white) | detector score median / p90 / max, real | same, model | verdict |
|---|---|---|---|---|---|
| base (500 Hz, 1.02 m; no adaptation) | 1.54 at q99 | 1.42 dB; 4.93 dB | 10.4 / 42 / 694 | 34.8 / 149 / 280 | spectrum close, q99 just outside |
| slow, 250 Hz, AntiAlias=true (the real windows were filtered before sampling) | 1.26 at q99 (all within 1.5) | **2.44 dB**; 6.11 dB | 15.3 / 69 / 897 | 36.4 / 185 / 479 | **fails** the 2 dB limit |
| slow, 250 Hz, AntiAlias=false (folded) | 1.20 at q99 | **2.56 dB** | same real | 32.4 / 163 / 409 | **fails** (slightly worse than without folding) |
| coarse, every 2nd channel (2.04 m), warning "fraction of noisy channels kept" | **1.78 at q95, 2.46 at q99** | 1.21 dB; 5.04 dB | 7.2 / 34 / 361 | 41.9 / 84 / 189 | **fails** the spread limit |

* Slow: the spread agrees, the spectrum is 0.4-0.6 dB outside the limit. Folding is not supported by the data (they were low-passed before sampling, so AntiAlias=true is the fitting assumption, and it is still outside).
* Coarse: the spectrum agrees; the spread of the channel level is too wide in the simulation. The white simulation alone is also too wide (q95 3.9 against 2.7 real, 1.45 times): the simulated fibre with a 2.05 m pulse
  and 2.04 m spacing fades more than the real fibre, which was sampled every 1.02 m with the same 2 m pulse and subsampled afterwards. That is a property of the simulator's fibre at this device (not of the noise model)
  and was not investigated further. The model adds to it (4.8 at q95).
* **Both cases stay locked:** `AdaptNoise=true` with a slower rate or a coarser spacing raises `dasim:simulate:noiseAdaptLocked` (the validation script unlocks them with `UnlockAdapt=true`). A higher rate or a finer spacing is an error
  (`noiseModelExtrapolation`) in any case. A different gauge works with a warning (shape only) but could not be checked on real data, because the gauge of the Brno data is unknown: not tested.
* Detector scores of simulated quiet windows with the model stay 2-6 times those of the real windows in every case (as in the base case); the white simulation scores 11.5 against 15.3 (slow) and 24.7 against 7.2 (coarse).
