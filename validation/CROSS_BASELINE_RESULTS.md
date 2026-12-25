# Baseline from other recordings of the same day, lower band, line-following score: results
Rules: `CROSS_BASELINE_RULES.md` (committed before any new score; Addendum 1 written after the dev scores of the pre-registered analysis were seen and before the descriptive additions were computed). **Exploratory. Fourth detector study on the same Brno data; the idea came from looking at the dev AND locked results; nothing here is an independent test. No claim that the detector works on real recordings.**
Code: `crossSetup, crossCoverage, crossExtract, crossScore, crossAnalyse, crossReport, crossStability, crossFigureWalking, lineScoreEb, lineScore, crossLineSim, crossLineSimReport, mcnemarExact` (all in `validation/`, library unchanged). Row-per-window CSV files (score, position, distance to path, threshold, pool size, correct): `results/cross_windows_<dev|locked2|locked4>_<p2|p3|p4>_<all|earlier>[_oldpool].csv`; counts: `cross_byclass_*.csv`, `cross_falsealarms_*.csv`. The pipeline was checked: v0 and B scores of the old windows equal `detectorStudyV2` exactly (85 windows, difference 0), and v0+Base, B+Base, both other bands and the line score equal `dasim.detect(..., Baseline=...)` / `lineScore` computed independently on three windows (relative difference 0).

## 0. The two statements that started this (checked first, from `detector_windows.csv`)
* **Quiet windows lie elsewhere: confirmed.** 57 of the 76 quiet windows start at channel 600 or beyond, only 6 of the 55 event windows do (49 events start at channels 1-232, 6 at 1041-1242). Both statements were added to the README and to DETECTOR_RESULTS / DETECTOR_V2_RESULTS.
* **Same fixed channels win: confirmed (positions rounded, +-1 channel).** Channel 53 is the maximum of wrong-position events in walking2, walking and fence (4 events); channel 91 in running and fence (4); channel 99 in fence (3); channel 304 in walking (2). With v0, 10 of the 11 walking events have the maximum in the wrong place.

## 1. Coverage (labels only)
Events with at least 3 quiet pieces (other recordings of the same day) for all but 15 of their 300 channels: **51 of 55** (dev 29 of 31: both fence windows of 7 Nov have only each other; locked 22 of 24: both vehicle events of auto4_144655 lack quiet pieces). Left out of every detector. Fewer than half were left out, so the study went on. **Earlier recordings only: 13 of 55** (dev construction 2, vehicle 11; nothing else, nothing locked), so the second table is small. Matched quiet windows (blocks 1, 301, 1001, 1301): 221 (dev 175, locked 46; per recording `cross_matched_per_recording.csv`; 172 dev and 30 locked windows had enough pieces for a baseline and were analysed). Pools had 115-172 windows (never below 20, so no "highest score" threshold; old-window pools 46-56). `cross_coverage_events.csv`.

## 2. Stability of channel levels (`cross_stability_*.csv`, figure `figures/cross_baseline_channel_levels.png`)
* Rank correlation of the quiet channel energies (8-200 Hz, channels 1-1663): **same day median 0.75 (0.34-0.93, 59 pairs), different days median 0.16 (-0.04 to 0.35, 61 pairs)**. A baseline from the same day is therefore much better than one from another day, but still far from identical.
* Channels 53 and 91-99 are always loud where they could be measured: rank percentile 0.89-0.99 (channel 53) and 0.97-1.00 (91-99) in the 10 recordings that have quiet pieces there (6 have none at channel 53 or 91-99). Channel 304 is **not** always loud (percentile 0.10-0.89 in the 6 recordings with data).

## 3. Part 2 (primary: B+Base against B). Pre-registered pool = matched quiet windows of the other dev recordings, rule Q at 5 %
Dev events (29 kept; walking 6, running 5, vehicle 16, construction 2), correct events: **v0 0, B 0, v0+Base 0, B+Base 0** (every class 0; B has 1 wrong position). Locked events (22 kept; walking 5, running 5, fence 12): **0 for all four**. McNemar B+Base against B: no discordant events, p = 1. **Verdict: no clear difference (both find nothing).** The thresholds are in the thousands because some matched quiet windows score very high (highest: windows of the manipulation and longboard recordings at channels 1301-1600; 5 % quantile of B+Base about 3900, event scores median 460). False alarms on the matched windows: dev v0 11/172 (6.4 %), B 11/172, v0+Base 9/172 (5.2 %, [2.8-9.6]), B+Base 9/172; on the old quiet windows 0-1 of 56; locked matched 0-2 of 30, old 0 of 12.
Earlier recordings only (13 dev events): 0 of 13 for all four; matched false alarms 9-11 of 156.
**What it means:** on the parts of the cable where the events are, the "quiet" windows score as high as or higher than the events, so a 5 % threshold from them is above (almost) every event, with or without the baseline. The earlier detection rates (DETECTOR_V2: 15 of 31 dev) came from quiet windows on another part of the cable (the claim of the question).

## 4. Descriptive additions (Addendum 1; they decide nothing)
(a) **AUC against the matched pool (dev, all kept events):** v0 0.73, B 0.76, v0+Base 0.65, B+Base 0.72, line 0.64; walking: v0 0.75, B 0.77, B+Base 0.73. The baseline does not raise the separation from the matched windows. (b) **Counts with the old quiet windows as pool** (rule Q, 5 %; the same events and windows):
| dev, 29 events | walking /6 | running /5 | vehicle /16 | construction /2 | all /29 | false alarms matched windows (172) | old (56) |
|---|---|---|---|---|---|---|---|
| v0 | 0 | 4 | 4 | 2 | **10** | 42 (24.4 %) | 3 |
| B | 0 | 1 | 3 | 0 | **4** | 30 (17.4 %) | 2 |
| v0+Base | 0 | 0 | 0 | 2 | **2** | 23 (13.4 %) | 2 |
| B+Base | 1 | 0 | 0 | 0 | **1** | 22 (12.8 %) | 2 |
McNemar: B+Base against B: only B+Base 1, only B 4, p = 0.375; v0+Base against v0: 0 against 8, **p = 0.0078 (the baseline is worse)**. Verdict that the rule would give for the primary pair on this pool: not "helps"; the baseline made detection worse or equal. Locked, old pool (22 events): v0 2, B 2, v0+Base 2, B+Base 0 (all running). Earlier recordings only, old pool (13 dev events): v0 3, B 6, v0+Base 2, B+Base 5. **The false alarms of every detector on the matched windows are 13-24 % when the threshold comes from the old windows: that is the size of the error of the earlier rates on the part of the cable with the events.**
(c) Diagnostics: score quantiles are in `cross_windows_*` (event B scores median 460; old quiet windows median 32, 90th percentile 170, maximum about 1e4; matched windows (B+Base) median 46, 90th percentile 820, 99th percentile 6200: a few very high matched windows are probably unlabelled activity or saturation, not investigated).

## 5. Part 3 (band; B+Base)
Dev correct events with the pre-registered pool: 8-200 Hz 0, 2-200 Hz 0, 8-60 Hz 0; matched false alarms 9/172 each: **tie, so 8-200 Hz is chosen by the rule** (locked part = the B+Base scores of part 2: 0 of 22). **Verdict: no clear difference.**
Descriptive (old pool, not part of the choice): 2-200 Hz finds **7 of 29** dev events (walking 6 of 6, running 1 of 5) against 1 of 29 for 8-200 Hz (p = 0.031, only 2-200 correct 6, only 8-200 0), 8-60 Hz 1 of 29; false alarms with the old-pool thresholds: matched windows 22/172 (12.8 %) for 8-200 and 2-200 (same count) and 17/172 for 8-60, old windows 4/56 for 2-200. All six walking events are from ONE recording (walking2), and the old pool is on another part of the cable: this is a hypothesis (the low band carries the walking energy), **not tested on the locked recordings** (the rule allows the locked run only for the chosen band, so this would need a new study). Earlier recordings only: 2-200 finds 2 of 13, 8-200 5 of 13.

## 6. Part 4 (line-following score)
**Simulation** (`cross_line_sim_*.csv`; device 1, 8 s, 40 sites per condition; thresholds from 200 background runs, checked on 200 new runs: false alarms 5.0 % [2.7-9.0] for both detectors with assumed noisy channels, 4.5 % [2.4-8.3] with the noise model):
| condition | event | B+Base correct /200 | line correct /200 | only line / only B+Base | p |
|---|---|---|---|---|---|
| noisy channels | walking 1.5 m/s | 132 (66 %) | 118 (59 %) | 0 / 14 | 0.0001 |
| | running 3 m/s | 167 (83.5 %) | 155 (77.5 %) | 0 / 12 | 0.0005 |
| | vehicle 10 m/s | 200 | 199 | 0 / 1 | 1 |
| | static sine (whole recording) | 161 (80.5 %) | 164 (82 %) | 3 / 0 | 0.25 |
| | all 800 | 660 (82.5 %) | 636 (79.5 %) | 3 / 27 | 8e-6 |
| noise model | walking | 191 (95.5 %) | 181 (90.5 %) | 0 / 10 | 0.002 |
| | running | 198 | 196 | 1 / 3 | 0.63 |
| | vehicle | 200 | 200 | 0 / 0 | 1 |
| | static sine | 198 | 198 | 0 / 0 | 1 |
| | all 800 | 787 (98.4 %) | 775 (96.9 %) | 1 / 13 | 0.002 |
**In simulation the line score is not better than B+Base: equal for the vehicle and the static event, worse for the walker and the runner** (the footsteps are separate impacts, the line averages them with the gaps). It does not "follow" anything better.
**Field, pre-registered pool:** dev 0 of 29 and locked 0 of 22 for both B+Base and the line (p = 1); matched false alarms dev 11/172 for the line against 9/172. Verdict: no clear difference. Descriptive, old pool: dev line 5 of 29 (walking 3 of 6, running 1, construction 1) against B+Base 1 of 29 (McNemar only line 4, only B+Base 0, p = 0.125; matched false alarms 29/172 = 16.9 % against 22/172); locked 0 of 22 both; earlier only dev 3 of 13 against 5 of 13. The expected weakness for short events (fence, locked) cannot be seen: 0 of 12 for both. The AUC against the matched pool is lower for the line (0.64 against 0.72).

## 7. Figures
`figures/cross_baseline_channel_levels.png` (levels of the 17 April recordings, event windows marked); `figures/cross_baseline_walking_window.png` (dev walking window with the median change of score: walking2, curve 1; before and after dividing by the baseline: the walker's steps stand out more, but the loud channels at 0-20 m, which the baseline does not remove for this window, still win).

## 8. What failed, doubts, limits
* **Failed:** the baseline from other recordings did not make any dev or locked event detectable at a 5 % threshold taken at the places of the events (0 of 29 and 0 of 22 for every detector, band and score); with the old thresholds the baseline made things worse (v0+Base 2 against 10; p = 0.008). The line score failed in simulation for walking and running.
* **Baseline quality:** 51 of 55 windows could be covered; "quiet" is "not labelled", so unlabelled activity inside the baseline pieces and inside the matched windows is possible and not checked; day-to-day rank correlation 0.16, same day 0.75.
* **Pool:** very high scores of some matched windows (a few recordings at channels 1301-1600) make the thresholds huge. The pre-registered rule was kept; a different pool or a robust threshold would give different counts, but that would be a fifth study on the same data.
* **Dependence:** events from 14 recordings, many from the same recording (the six walking events are one walker); McNemar p values are optimistic. The locked recordings were seen before; their baseline pieces (quiet parts only) were used for dev windows.
* **Earlier recordings only:** 13 events, no locked event: nothing can be concluded.
* The simulated line test used one device and 8 s recordings.
* Not tested: other bands on the locked recordings; the baseline of a recording made on another day; any real-time use.
