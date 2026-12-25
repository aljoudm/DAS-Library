# Noise model from real quiet recordings: rules (written before the comparison was run)

Function under test: `dasim.noiseFromRecording` and `dasim.simulate(..., NoiseModel=nm)`.
Script: `validation/noiseModelBrno.m`. Results will be in `validation/NOISE_MODEL_RESULTS.md` and `validation/results/noise_model_*.csv`.

## Data
* Only the quiet windows of the **dev** recordings of the public Brno dataset (Tomasov et al. 2025), as cut for the detector study
  (300 channels, 8 s, 500 Hz after the dataset's own low-pass at 200 Hz, quiet = at least 100 channels and 10 bitmap rows away from every labelled curve).
  The locked recordings are never opened (the script filters on the role before reading any file).
* The dev recordings are sorted by name; the 1st, 3rd, 5th... form the **estimate set**, the 2nd, 4th, 6th... the **held-out set**.
  A held-out window therefore comes from a recording that contributed nothing to the model.
* The windows are imported with `dasim.importRecording` (units unknown, gauge unknown: both stored as "unknown").

## Model
`nm = dasim.noiseFromRecording(estimate windows)` with its default band [8 200] Hz. No parameter is chosen after looking at the held-out set.

## Simulated side
Device: `dasim.device("generic", ChannelSpacing=1.0209523, Resolution=2, PulseRate=500, FiberLength=306.3)` (300 channels; spacing, rate and
resolution are those of the recordings; the gauge, 10 m, is a [SIM SETTING] because the dataset does not give one).
Windows: 30 simulated recordings of 8 s, seeds 1000, 1010, ... (spaced by 10), each with (a) the default white noise, (b) NoiseModel=nm.
No MatchLevel (the unit of the Brno data is unknown): only quantities that do not depend on the unit are compared.

## What is compared (held-out real windows against the 30 simulated windows)
1. Spread of the noise level along the fibre: per window, rms in 8-200 Hz of every channel divided by the median over the channel; the quantiles
   5, 25, 50, 75, 95, 99 % and the maximum of all channels of all windows.
2. Spectrum shape: per window, the median over channels of the power spectrum in 64 bins from 0 to 250 Hz, normalised to the mean over 0-200 Hz;
   the average over windows; difference real/simulated in decibels per bin, summarised as the rms of the difference over bins up to 200 Hz.
3. Detector score (default detector, no threshold) of every window: median, 90th percentile and maximum. This shows what the noise model does to
   false alarms. The detector is **not** changed.

## How agreement is read (stated now, not tuned afterwards)
* "Close" = within a factor 1.5 (1.8 dB in power, 1.5 in amplitude ratio) at every quantile listed in 1 and an rms difference of at most 2 dB in 2.
* Anything else is reported as a difference with its numbers and is **not** repaired by changing the model after the fact.
* Expected before running: the white-noise default will not match the real spectrum (the real windows contain environmental noise, not only receiver
  noise); the model should match the spectrum shape because it copies it; the spread of the level along the fibre may be narrower in the simulation,
  because the measured spread is applied to the field noise and then passes through the gauge and window of the device (smoothed along the fibre twice).
* The model cannot separate receiver noise from unlabelled activity; see the list in the help of `dasim.noiseFromRecording`.

## Addendum, written after the first comparison and before any further run (version 2 of the model)
The first version of the model (copy the whole measured spread of the channel level into the simulated noise) was run on split 1 as described above.
Its numbers are kept unchanged in the results file and in `results/noise_model_v1_*.csv`. It did not agree with the held-out windows (spread of the level
too wide, detector scores 15 times too high): the simulated fibre already makes the ordinary spread of the level by itself (fading of the backscatter),
so copying the spread counted it twice. Version 2 copies only the **fixed noisy channels** (fraction and ratio of the channels that are outliers by
the robust rule in the help of `noiseFromRecording`) and the spectrum shape. This is a change of the design of the model, made after seeing split 1.
Therefore version 2 is judged on **split 2** (swapped roles: the former held-out recordings estimate the model, the former estimate recordings are
held out), and split 1 is shown too but marked as seen. The criteria of "Close" above are unchanged. The model has no tunable parameter.

## Addendum 2 (version 3 of the model: per-recording noisy channels), written before the run
Fault found by the user in version 2: the channel rms of all recordings was pooled before each recording's own level was removed, so an ordinary channel
of a louder recording could count as "noisy". Version 3 finds the noisy channels inside each recording (window), keeps one fraction and one ratio per
recording (windows of one recording file are grouped), and `simulate` draws one recording of the model per simulated run (stream Seed+5).
Judgement, once: **leave-one-recording-out on the 13 dev recordings** (model from 12 recordings, tested on the windows of the 13th; 6 simulated windows per
fold, seeds 2000, 2010, ...; the real windows of all folds and the simulated windows of all folds are pooled). Same metrics (1-3) and same "Close" limits as above.
Both earlier splits were seen, so this is NOT an independent validation. If the detector scores are still too high this is reported and nothing more is tried
(no further versions). The versions 1 and 2 numbers stay in the results file. The locked recordings are not read.

## Addendum 3 (AdaptNoise: a different sampling rate or channel spacing), written before the run
Check of `simulate(..., NoiseModel=nm, AdaptNoise=true)` on real data, same leave-one-recording-out machinery as addendum 2 (`noiseModelLoo.m`, dev only, locked not read):
* "slow": the real held-out windows are made slower (250 Hz: the library's FFT low-pass at 0.4 x 125 Hz, every 2nd sample); the simulation uses the model measured at 500 Hz, a device with PulseRate 250 Hz,
  AdaptNoise=true and AntiAlias=true (the real windows were filtered before sampling). Band for all metrics: 8-100 Hz. "slowfold": the same real windows against AdaptNoise=true, AntiAlias=false (folding); shown to
  see which assumption the data support; the default of `simulate` is AntiAlias=false.
* "coarse": every 2nd channel of the real windows (spacing 2.0419 m, 150 channels); simulation: model measured at 1.0209523 m, device spacing 2.0419 m (resolution 2.05 m, so that the pulse is not shorter than one sample), AdaptNoise=true (warning: the fraction of noisy channels is kept, [ASSUMED]).
* Metrics 1-3 and the "Close" limits are those above (spread within a factor 1.5 at every quantile q5-max, spectrum shape within 2 dB). Detector scores are reported, not judged.
* A case that does not agree within the limits stays **locked**: `AdaptNoise` then raises an error for that case. Which cases are locked is decided only from this check.
