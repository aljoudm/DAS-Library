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
- "dev" recordings were used to propose ranges, "locked" recordings were kept out of the proposal (chosen before this study in another project):
  walking: dev `walking2_2023-04-17T122153`, locked `walking_2023-04-17T121933`; vehicle: dev 3 recordings, locked `auto4_2023-06-06T144655`.
- Running has one recording: events with an even curve number play "dev", the others "locked" (weak evidence: one session, same people).
- **The locked recordings have now been used once** (to check the walking ring-frequency range). **They must not be used to tune again.** Any further
  change needs new recordings.

## Status by class
| class | status | what was found |
|---|---|---|
| walking | partly validated; one range changed | step interval, burst width, spectrum centroid and slope match. Ring frequency was too high: range for the data sets changed to 8-39 Hz `[FITTED: Brno, 6 events; checked on 5]` (event defaults unchanged). **Not matching:** spatial width (real 1-3 m, simulated 6-22 m; with a 4 m gauge 2-5 m), burst decay of the locked events slightly longer, regularity of the steps. |
| vehicle | **not validated: passage time and spectrum are wrong** | simulated passage at one channel 0.4-1.3 s, real median 0.13 s (0.10-0.63); simulated spectrum is one tone over a flat floor, real is broad and falls steeply. Needs a moving source with a real Speed (first task after the abstract). Not patched. |
| running | not changed | one recording; step interval matches (0.36 s); ring frequency and burst decay differ, evidence too thin to change anything. |
| climbing | **not validated** | "fence" mixes climbing and knocking on fences (paper). The 12 short events (0.3-0.5 s) are knocks ("fence impacts", high frequency, near the noise, one every 1.4 s); the two long events (one each in `plot_` and `kopani_plot_`) are single events of unclear type. `results/fence_description.csv` describes them; nothing was compared or tuned. |
| digging | **not validated with this dataset** | the Brno "construction" recording is machine work for a new laboratory, not a person digging by hand. |
| animal, background | not tested | no data. |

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
