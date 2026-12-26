# Another instrument: event or background on the Cao et al. (2023) data set (rules: CAO_RULES.md, written before any score)

Question: event (dig, knock, water, shake, walk pooled) or background, no position. 12 points of 10 m, 10,000 time points per sample. Data used as downloaded from the links of the data set's page into a folder outside the repository (15,418 of 15,419 files: one test background sample, `220112_cxm_background_01_single_data_2`, could not be downloaded, the server returned an empty answer; nothing from the data set is in this repository). Script: `caoTest.m`; results: `results/cao_*.csv`. No code that comes with the data was run. Each file is scored once; the sampling rate of a sample is not in the files (5 km fibre 12.5 kHz or 10 km fibre 8 kHz, from the article); main result with 12.5 kHz, 8 kHz as sensitivity check.

**How their training and test parts were made:** by sample, 8:2, not by recording run: 423 of the 424 recording runs in the test part also have samples in the training part, so test samples are close relatives of training samples (neighbouring cuts of one recording). Our detector has no learned parameters; only the choice of one of six settings and the threshold come from the training part, so the leak is small for us, but a second, stricter split is given: grouped by recording day (seven folds of three days; settings and threshold from the other six folds, each fold scored once).

## Settings (training part, 12.5 kHz) and the choice
| setting | AUC on training | threshold (5 % of training background) | training detection rate |
|---|---|---|---|
| as is, 8-200 Hz | 0.809 | 22.5 | 0.306 |
| as is, 2-200 Hz | 0.708 | 28.9 | 0.179 |
| adapted (Smooth 3), 8-200 Hz | 0.808 | 33.0 | 0.292 |
| adapted, 2-200 Hz | 0.710 | 40.5 | 0.183 |
| **blocks (0.1 s, Pool max), 8-200 Hz** | **0.851** | 85.5 | 0.343 |
| blocks, 2-200 Hz | 0.806 | 95.5 | 0.276 |

The detector as it is (EdgeChannels=0 was the only change that had to be made; with 12 points the 8 edge channels cannot be skipped) has AUC 0.81; the smallest adaptation (Smooth=3) does not change it; short blocks help (0.85). "Blocks" was chosen in the original split and in all seven day folds.

## Result (12.5 kHz), one run on the test part
| | original split (3,083 test samples) | day-grouped split (15,418 samples, 7 folds) |
|---|---|---|
| detection rate, all event classes | 0.343 (Wilson 0.324-0.362; over recording runs 0.298-0.388) | 0.365 (0.357-0.374; 0.322-0.410) |
| dig | 0.560 (0.470-0.659) | 0.595 (0.515-0.679) |
| knock | 0.213 (0.124-0.297) | 0.247 (0.159-0.328) |
| water | 0.100 (0.052-0.160) | 0.138 (0.088-0.194) |
| shake | 0.040 (0.020-0.065) | 0.026 (0.017-0.038) |
| walk | 0.814 (0.755-0.872) | 0.838 (0.806-0.870) |
| false alarms on background (target 0.05) | 0.037 (0.018-0.060) | 0.069 (0.041-0.102) |
| AUC event against background | 0.860 (0.819-0.895) | 0.853 (0.812-0.888) |

Intervals in brackets for the classes are over recording runs (bootstrap, 2000 resamples; 424 and 441 runs); the Wilson interval is narrower and treats samples as independent. The day-grouped split gives the same picture as the original one (AUC 0.853 against 0.860): the leak by sample does not explain the result, as expected for a detector without learned parameters. The false-alarm rate on unseen days is 6.9 %, above the 5 % that the threshold was set for (the interval 4.1-10.2 % includes 0.05): a threshold from other days is a little too low.

## Sensitivity: 8 kHz instead of 12.5 kHz (same rules; chosen setting again blocks 8-200 Hz)
Original split: detection 0.424 (0.377-0.473), walk 0.906, dig 0.649, knock 0.263, water 0.191, shake 0.126; false alarms 0.044 (0.020-0.074); AUC 0.896 (0.861-0.925). Day-grouped: 0.442 (0.398-0.488), false alarms 0.069, AUC 0.892 (0.857-0.921). The assumed sampling rate matters (the samples do not say which fibre they come from); we report 12.5 kHz as fixed beforehand and do not choose the better one.

## What this shows and does not show
* The detector built on a quite different instrument and cable separates large, strong events (walk 0.81-0.84, dig 0.56-0.60 at 5 % false alarms) from background without any change except the number of edge channels; it does **not** find weak events (knock 0.21-0.25, water 0.10-0.14, shake 0.03-0.04). It is an energy detector; shake and water leave little energy in 12 points in 0.8-1.25 s.
* AUC 0.85-0.86 is far from the accuracies that the article reports for neural networks. No comparison is made: those networks name the type of event, ours says only that something happens, and they were trained on this data set, ours was not.
* Doubts: samples are cuts around the disturbance, whereas background samples are cuts from quiet stretches, which makes event against background easier than a continuous record; the sampling rate is an assumption; recordings of one group of people on a few days; no position was tested, so nothing is said about the position error on this instrument.
