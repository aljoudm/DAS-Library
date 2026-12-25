# Detector on real recordings: results (rules: DETECTOR_RULES.md, written before the run; nothing tuned, nothing fixed)

`dasim.detect` with its defaults (Band 8-200 Hz, 8 edge channels, Smooth 5) on 8 s x 300-channel windows of the Brno recordings.
Threshold per recording from the quiet windows of the other recordings, target 5 % false alarms per window.
Run: `W = detectorStudy(root); [T, Q] = detectorReport(W);` (about 25 minutes of reading). Tables: `results/detector_*.csv`.

| class | event windows | correct | wrong position | missed | median position error (correct ones) |
|---|---|---|---|---|---|
| walking | 11 | 0 (0-26 %) | 2 (5-48 %) | 9 (52-95 %) | - |
| running | 10 | 1 (2-40 %) | 0 (0-28 %) | 9 (60-98 %) | 0.5 m |
| vehicle | 18 | 1 (1-26 %) | 0 (0-18 %) | 17 (74-99 %) | 0.7 m |
| fence (climbing/knocking) | 14 | 0 (0-22 %) | 0 (0-22 %) | 14 (78-100 %) | - |
| construction (machines) | 2 | 2 (34-100 %) | 0 | 0 | 0.3 m |
| all events | 55 | 4 (3-17 %) | 2 (1-12 %) | 49 (78-95 %) | 0.5 m |

False alarms on quiet windows: 4 of 76 = 5.3 % (95 % interval 2.1-12.8 %), as targeted. Intervals are 95 % Wilson intervals.

**The detector, as it is, misses most real events at this threshold: 49 of 55.** Reasons seen in the numbers (not fixed here):
- The thresholds are high (120-266) because a few "quiet" windows score very high (6 of 76 above 100: loud fading channels or unlabelled activity). The event scores are
  mostly below that: median 63 against 9 for the quiet windows.
- The scores do separate events from quiet windows when no threshold is applied: AUC 0.89 over all events (walking 0.92, running 0.94, vehicle 0.87, fence 0.84, construction 0.98).
- The position is right even below the threshold in most running windows (9 of 10 within 10 m of the label at any score), 12 of 18 vehicle windows, 7 of 14 fence windows,
  but only 1 of 11 walking windows (the walker is weak against fixed noisy channels).
This is information, not a tuned result: a threshold from a robust quantile, a normalisation by channel, or a longer window were NOT tried.

Recordings used before: `dev` (36 event windows) and `locked` (19) roles as in README.md; the dev recordings fixed parameters of the simulator (walking ring frequency, speed ranges,
moving-vehicle spectrum). The detector was never run on them before and no result of this study enters the simulator.
Limits: another interrogator and site, unknown units and gauge, hand-drawn labels, a 10 m tolerance chosen beforehand, quiet windows are only "not labelled", few events per class, fence events last 0.3-0.5 s inside 8 s.


Where the windows lie on the cable (added 2026-12-26, from detector_windows.csv): 57 of the 76 quiet windows start at channel 600 or beyond, but only 6 of the 55 event windows do. The threshold, the false-alarm rate and the AUC therefore compare quiet windows from one part of the cable with event windows from another part; the false-alarm rates are not rates at the places of the events. In the wrong-position events the same fixed channels win in several recordings (channel 53 in walking, walking2 and fence; channels 91-99 in running and fence; 304 in walking); 10 of the 11 walking events have the maximum in the wrong place.
