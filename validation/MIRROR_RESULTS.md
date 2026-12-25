# Part A: why did the matched quiet windows give zero? The cable comes back (results)
Exploratory; labels, band energy (8-200 Hz) and correlation only; the library is unchanged. Scripts: `mirrorEnvelopes, mirrorExperiment, mirrorShuffle, mirrorFigure, mirrorContamination` (`validation/`). Data in `tempdir`, not in the repository.

## Hypothesis
The fibre goes out and comes back in the same cable: an event at channel c is seen again near S - c, and only one copy is labelled. Then "quiet" windows contain real events.

## 1. Cable route
Not in the dataset files (labels, loader README) and not in the abstract; the article text itself could not be read (the publisher page returned HTTP 503 twice). So the route is **not documented here; the evidence below is from the data**.

## 2. Correlation test (109 labelled curves of all 16 recordings, every class folder)
For every curve: log band energy in 0.1 s bins at the channel of the curve (following a moving curve) against the same at S - c(t), curve rows +-2 s, partners at least 150 channels away.
* Mean correlation over all curves is **0.47 at S = 1632** (all other S in 1450-1800: median 0.056, sd 0.103). The curve around the peak is narrow (S = 1631-1633).
* **Split half:** S estimated on odd recordings (peak 1636, mean r 0.45) gives r = 0.41 on the even recordings (their own peak 1632, r = 0.51); estimated on the first 8 recordings (S = 1632, r 0.38) it gives r = 0.54 on the other 8 (others median 0.07, sd 0.12).
* **Shuffled time:** with the time bins of the partner permuted (500 shuffles) the mean r is 0.000 +- 0.011 (largest 0.036); the true 0.470 is 41 sd above. 84 of 109 curves have r > 0.3, 56 have r > 0.5. The best S of 69 of 109 curves lies in 1625-1650.
* Per day: 17 April S = 1632 (97 curves, r 0.49); 6 June S = 1630 (10 curves, r 0.41). (Two curves of 7 Nov: too few.)
* A shift hypothesis (c + D) has a peak driven by a few curves of one half (0.73 in one half, 0.26 in the other): not supported.
**The hypothesis holds: the second copy is a mirror image at S about 1632 (6 June about 1630), seen in all three recordings of the figure.** Cause (loop, return fibre) not documented, not proven by a route; the data are consistent with it.

## 3. Waterfalls: `figures/mirror_waterfalls.png`
Manipulation (labels at 138-221, copy at 1430-1487), longboard (labels 116-367, the moving board's copy runs the other way at 1290-1500) and the car recording auto (white = labels, magenta = predicted copy 1632 - c): the predicted curves lie on real energy in all three. In manipulation the "quiet" loud channels 1430-1487 are the copy.

## 4. Contaminated "quiet" windows (labels only; window contaminated if a labelled curve's mirror interval +-100 channels meets the window channels while the curve is active +-1 s)
| set | contaminated |
|---|---|
| old quiet windows (the 76 of all detector studies; channels 1-300, 301-600, 601-900, 901-1200, 1201-1500) | **2 of 76** (dev 2 of 61, locked 0 of 15) |
| **matched quiet windows (221, this study)** | **129 of 221** (dev 103 of 175, locked 26 of 46); **19 of the 20 highest B+Base scores among the dev matched windows are contaminated** |
| baseline pieces: (channel, piece) entries called quiet that are really mirror copies | 24,158 of 149,084 = 16.2 % (per recording 0.2-29 %); 9 of 55 event windows have more than 10 % contaminated entries in their baseline (median share 2 %) |
| **windows behind the measured noise model (the 61 dev quiet windows)** | **2 of 61 (3 %)** |
The matched windows were put exactly where the events are, which is where the mirror copies of the events are; the old windows (mostly channels 600+) mostly are not. This explains the thresholds in the thousands and the 0 detections: **the fault is in the test (my quiet definition), not in the detectors.** The old results of the matched-pool analysis are kept (they stay in CROSS_BASELINE_RESULTS.md) and are **replaced** by the corrected test of the next part.
**The noise model is not materially contaminated by labelled events** (2 of 61 windows; their v0 scores are not higher than those of the others: median 6 vs 9), so the Monte Carlo results that use it are not affected by this. Not excluded: unlabelled activity in the 61 windows (not checked), and the 2 windows could be removed in a rerun.

## 5. Position without a threshold (dev 29 and locked 22 kept events; distance of the position of the maximum to the labelled path <= 10 m)
Counts confirmed: v0 / v0+Base / B+Base **17 / 23 / 24 of 29** (dev) and **10 / 14 / 16 of 22** (locked); B 20 / 13.
**Chance level** (share of the 284 allowed channels within 10 m of the path of the event, mean per event): dev 36 % = 10.5 +- 2.5 events of 29 (construction 25 %, running 37 %, vehicle 40 %, walking 30 %); locked 25 % = 5.4 +- 2.0 of 22 (fence 22 %, running 41 %, walking 16 %). B+Base is 5.4 sd (dev) and 5.3 sd (locked) above chance; v0 2.6 and 2.3 sd. By class (found / chance): dev vehicle v0 10 / 6.3, B+Base 13 / 6.3; walking v0 1 / 1.8, B+Base 4 / 1.8; locked fence v0 5 / 2.6, B+Base 9 / 2.6; locked walking v0 0 / 0.8, B+Base 2 / 0.8. So the baseline does improve the position above chance, and fast vehicles have a high chance level (40 %), as expected. These windows are centred on the events (the window is cut around the event), which favours any detector near the centre: not a test of searching a long cable.
