# validation: simulated event waveforms against real recordings

Not part of the library (`+dasim`); nothing here is needed to use it.

**Data:** public Brno DAS dataset. Tomasov, Zaviska, Dejdar, Klicnik, Horvath, Munster (2025), *Comprehensive Dataset for Event Classification
Using Distributed Acoustic Sensing (DAS) Systems*, Scientific Data, doi 10.1038/s41597-025-05088-4; data doi 10.6084/m9.figshare.27004732, licence CC BY.
**The recordings are not in this repository** (the dataset is 47 GB). Never commit them.

    runValidation("path/to/das_brno")      % folder with extract/ (labels) and raw/ (h5); about 10 minutes; writes results/ and figures/

## Method
Scale-free features only (no absolute amplitude, the real units are unknown): step interval, burst decay time, burst width, spectrum shape
(band fractions 8-20/20-40/40-80/80-200 Hz, centroid, peak, slope), passage duration at one channel, spatial width.
Real: 20 kHz resampled to 500 Hz with the same FFT low-pass as the data sets, the channel where the annotated curve is strongest.
Simulated: the same features, 40 windows per class and two devices (A: `generic`; B: 2 m resolution, 1 m spacing, 10 m gauge assumed,
2.5 W so that its SNR equals that of A), natural variation of `dasim.event` on.

## Which recordings were used for what
(The walking ring-frequency range and the moving-vehicle ranges were fitted on dev recordings only.)
- "dev" recordings were used to propose ranges, "locked" recordings were kept out of the proposal (chosen before this study in another project):
  walking: dev `walking2_2023-04-17T122153`, locked `walking_2023-04-17T121933`; vehicle: dev 3 recordings, locked `auto4_2023-06-06T144655`.
- Running has one recording: events with an even curve number play "dev", the others "locked" (weak evidence: one session, same people).
- **The locked recordings have now been used once** (to check the walking ring-frequency range). **They must not be used to tune again.** Any further
  change needs new recordings.

## Status by class
| class | status | what was found |
|---|---|---|
| walking | partly validated; one range changed | step interval, burst width, spectrum centroid and slope match. Ring frequency was too high: range for the data sets changed to 8-39 Hz `[FITTED: Brno, 6 events; checked on 5]` (event defaults unchanged). **Not matching:** spatial width (real 1-3 m, simulated 6-22 m; with a 4 m gauge 2-5 m), burst decay of the locked events slightly longer, regularity of the steps. |
| vehicle, static (`Speed=0`, `vehicle_static`) | **not validated: passage time and spectrum are wrong** | simulated passage at one channel 0.4-1.3 s, real median 0.13 s (0.10-0.63); simulated spectrum is one tone over a flat floor, real is broad and falls steeply. Left as it was. |
| vehicle, moving (`Speed>0`) | partly validated, **tuned on the dev recordings** | see "Moving sources" below |
| running | not changed | one recording; step interval matches (0.36 s); ring frequency and burst decay differ, evidence too thin to change anything. |
| climbing | **not validated** | "fence" mixes climbing and knocking on fences (paper). The 12 short events (0.3-0.5 s) are knocks ("fence impacts", high frequency, near the noise, one every 1.4 s); the two long events (one each in `plot_` and `kopani_plot_`) are single events of unclear type. `results/fence_description.csv` describes them; nothing was compared or tuned. |
| digging | **not validated with this dataset** | the Brno "construction" recording is machine work for a new laboratory, not a person digging by hand. |
| animal, background | not tested | no data. |

## Moving sources (version 0.2)
`dasim.event(..., Speed=, Direction=)`: walking steps fall at their own positions along the path; a moving vehicle is broadband noise with a maximum at
`EngineFrequency`, falling as f^-SpectralSlope above it, plus a weak tone, in a 4 m wide section moving along the fibre. Equations: see `help dasim.event`.
`runValidation` writes `results/moving_walking.csv`, `results/moving_vehicle.csv` and the figures `paper_waterfalls.png` (real | new simulation, same axes),
`moving_compare.png` (real | old | new) and `moving_spectra.png`.

**What was tuned, and on what.** Speed ranges are measured from the label curves of the dev recordings (`dasim.internal.speedRange`).
The moving vehicle's `EngineFrequency` [16 48] Hz and `SpectralSlope` [4 8] were chosen from the 16 dev vehicle events only (peak frequency 18-46 Hz, spectrum slope -4.3 to -0.6;
the slope range was picked by a search over simulated windows for the best coverage of the dev slopes). The 2 held-out vehicle events (`auto4_2023-06-06T144655`)
had already been looked at in the earlier study, so they are **not an independent test**: they are shown for information only.
No tuning used them.

Device B, simulated 5 / 50 / 95 %, against real dev events (min / median / max, n = 16), vehicle:

| feature | real dev | old (static) | new (moving) | dev events inside the new 5-95 % |
|---|---|---|---|---|
| passage time at a channel [s] | 0.10 / 0.13 / 0.63 | 0.42 / 0.66 / 1.3 | 0.11 / 0.15 / 0.30 | 10 of 16 |
| spectrum slope 10-100 Hz | -4.3 / -2.3 / -0.6 | -0.8 / -0.4 / 0.0 | -4.6 / -2.8 / -0.9 | 15 of 16 |
| peak frequency [Hz] | 18 / 30 / 46 | 9.9 / 27 / 44 | 18 / 32 / 44 | 15 of 16 |
| spatial width [m] | 1.0 / 1.0 / 4.1 | 21 / 24 / 26 | 7 / 8 / 10 (gauge 4 m: 3.0 / 3.5 / 5.0) | 0 of 16 |
| band 80-200 Hz share | 0.001 / 0.018 / 0.19 | 0.015 / 0.051 / 0.18 | 0.001 / 0.005 / 0.028 | 13 of 16 |

The passage time and the width depend mainly on the gauge length (about (Width + Gauge)/Speed and Gauge), which is not in the data files: with an assumed
10 m gauge the width stays 2-8 times too large, with 4 m it fits. Held-out (2 events, not independent): slope 0 of 2 and passage 0 of 2 inside the 5-95 % range
(both at its edge, 0.108 and 0.31 s against 0.11-0.30 s), peak 1 of 2.
**Still wrong or unclear:** the real vehicle waterfall shows short scattered bursts over loud fixed channels, not a clean diagonal band (the labelled
curves are hand-drawn and wiggly); the real spectrum has less energy above 80 Hz than ours; spatial width (above); amplitude does not change with distance or speed.

Walking: a moving walker changes none of the scale-free features measurably (steps 1.1-1.9 m/s move 9-15 m in 8 s, less than the gauge):
interval, burst decay, spectrum and width are those of the static walker (`results/moving_walking.csv`). The gain is the waterfall: steps follow the path as in the real data.

## Low frequencies (report only, nothing changed)
Our analysis starts at 8 Hz. Real walking was repeated with a 2-200 Hz band (`checkLowBand.m`, `results/walking_lowband_check.csv`):
in 11 of 11 events the spectrum rises towards the lowest bin (peak at 2 Hz, the band edge), and a median of 85 % of the 2-200 Hz energy is below 8 Hz.
So the true peak, if there is one, is below 8 Hz and cannot be located with this analysis; the 2-8 Hz power at the event channel is a median 3.6 times that of a channel 50 m away
(8-20 Hz: 5.6 times, 20-60 Hz: 5.0 times), so the low band does carry the event, with a contrast comparable to the higher bands.
This does not say that the detector's 8 Hz limit loses detection performance (not tested). The stored quantity of the real data is unknown: if it is phase (not
a strain rate), a red spectrum is expected.

## Limits
Another interrogator (about 2 m optical resolution, gauge length unknown), another site (a telecom cable buried about 1 m deep beside a pavement,
which may explain differences in the spectrum and in the width), few recordings (walking 11 events in 2 recordings, vehicle 18 in 4, running 10 in 1),
real sources that move versus simulated sources that stay in one place, unknown units. Peak-detection thresholds are rough, so the regularity of the steps is uncertain.
Device B and its power are assumptions. These tables describe this dataset; they do not show that the simulator is right for other sites or instruments.

Files: `results/*.csv` (feature tables, parameter proposals), `figures/*.png` (real and simulated waterfalls and spectra).

## Detector on real recordings
`DETECTOR_RULES.md` (written before the run) and `DETECTOR_RESULTS.md`: `dasim.detect` unchanged on 8 s x 300-channel windows of the Brno recordings; 4 of 55 events detected
correctly at a 5 % false-alarm threshold taken from quiet windows of the other recordings (the scores themselves separate events from quiet windows with AUC 0.89). Nothing was tuned or fixed.

## Detector options for real recordings
`DETECTOR_V2_RULES.md` (before) and `DETECTOR_V2_RESULTS.md`: normalisation, short windows and a robust threshold, separately and combined; chosen on dev recordings only, run once on the locked ones as a check.
The baseline files of the first study are unchanged.

## Noise model from quiet real recordings
`NOISE_MODEL_RULES.md` (before, with an addendum written after the first comparison) and `NOISE_MODEL_RESULTS.md`: `dasim.noiseFromRecording` estimated from half of the Brno dev quiet recordings and compared
with the quiet windows of the other half (script `noiseModelBrno.m`; the locked recordings are not read). Spectrum shape and level spread agree; the detector scores of the simulated windows do not. Version 1 of the model is reported unchanged.
