# Rules for the multi-alarm detector study (Part 3), written BEFORE any score

**Why.** `dasim.detect` gives one answer per recording or tile: the loudest place. The Brno recordings often hold several activities at once and most tiles hold hidden activity (`HIDDEN_RESULTS.md`), so a correct detection of an unlabelled activity counts as a wrong position. A real system reports a list of alarms. This study asks whether a list of alarms finds the labelled events more often than one answer, and how much of that is chance. Everything is reported, good or bad.

## What is seen before
All 16 Brno recordings were used earlier (dev, seen, final). **There is no untouched recording.** The results below are therefore *not* a test on new data. The protection is nested leave-one-recording-out (below); it does not remove the fact that the recordings were looked at when the earlier detectors were designed (the options here were NOT tuned on a held-out recording but earlier decisions, e.g. 10 m tolerance, 0.5 s blocks, 2-200 Hz, came from the earlier studies).

## Step 1: why movement fails (before any new detector)
For every labelled unit (curve x piece x copy; tile that contains its path) of the recordings longboard, longboardroad, regularshit, walking and the car recordings that is **not found** by the basic detector v0 (default `dasim.detect`, no baseline, threshold from the quiet tiles of the other recordings, 95 % rule), the winning place of v0 (channel of the maximum) is classified by the FIRST of these rules that applies:
1. **other labelled event**: within 10 m of the path (direct or mirror copy) of another labelled curve of the same piece (any recording row of the same piece) at the time of the winning block (+-1 s);
2. **unlabelled activity**: the winning channel is marked in the hidden-activity mask of that piece (`hiddenActivity.m`, rules in `HIDDEN_RESULTS.md`);
3. **loud channel**: the quiet energy of the winning channel (median over the quiet entries of the other recordings of the same day) is above 3 x the median over the cable;
4. **weak signal / not explained**: none of the above (the labelled event did not rise above everything else, or something unknown won).
Counts are reported per recording and in total. v0 has no baseline, so rule 3 can apply to it. No score is changed by this step.

## Step 2: the multi-alarm detector (option `Alarms=true` of `dasim.detect`, off by default)
Input: block energies (0.5 s blocks, band as chosen), divided by the channel baseline if `Baseline` is used. Everything is computed per block:
* local contrast: `Z = log(E / movmedian over +-LocalWindow channels of the same block)`, then `movmean` over 5 channels and `Persist` blocks. A place is compared with its own neighbourhood and (with Baseline) its own quiet level, so one loud channel raises only its own neighbourhood;
* candidates: local maxima of Z along the cable (separated by at least `MinSeparation` metres in a block) with Z above the threshold;
* tracks: candidates of neighbouring blocks within 5 channels are joined to one track; the track's score is its maximum Z, its position and time are those of the maximum;
* final list: tracks sorted by score; a track is dropped if a stronger kept track is within `MinSeparation` and overlaps it in time (+-1 block);
* the list is returned with position [m], score, time [s], block range, rank.
**Threshold:** a scalar on Z, chosen so that 5 % of the QUIET TILES (300 channels, one 8 s piece, edge 8 channels excluded) contain at least one alarm (the ceil((n+1)*0.95)-th smallest tile maximum). So the tile-level false-alarm rate is the same as for the basic detector; the number of alarms in a tile is an additional output.

## Step 3: what counts as found, and chance
* **Found**: at least one alarm of the list whose peak lies within 10 m of the labelled path **at the time of its peak block** (path points within +-1 s of the block; same rule as `tileReport.m`). A unit (curve x piece) is found if found at either copy (direct or mirror) as before; both copies are reported separately as well.
* More alarms raise the chance of a lucky hit. Always reported: alarms per event tile (mean, median, 90th percentile) and per quiet tile; **chance level for that number of alarms**: for each unit p = mean over the 16 blocks of the share of allowed channels within 10 m of the path in that block (as in `tileReport.m`), chance with n alarms = 1-(1-p)^n with the unit's own number of alarms n (alarms of random place and time); and the found rate using only the first 1, 3 and 5 alarms (with their chance levels).
* Position error: distance of the nearest alarm of the list to the path in the best block, median and quartiles of the found units.

## Step 4: mirror copy as judge (NOT used inside the detector in the main result)
An alarm at cable channel C in block b is **confirmed** if the Z field (same processing, same block +-1) at channel S0-C +-3 channels exceeds half of the alarm threshold; otherwise **unconfirmed**. S0 = 1632 (2023-04-17) or 1630 (2023-06-06) as found in `MIRROR_RESULTS.md`. Validation: (a) the share of alarms that are found (within 10 m of a label) and confirmed; (b) the same with a wrong mirror sum S0+37 and S0-61 (null level of confirmation by chance); (c) the share of confirmed among alarms not near any label (real vibration without a label?) against the wrong-sum level. The mirror copy exists only in recordings from this cable: no claim is made for cables without a return.

## Step 5: nested leave-one-recording-out over all 16 recordings
For a held-out recording h, EVERY choice is made on the other 15 recordings only: the option set (grid below) is the one with the highest found rate with the first 3 alarms on the 15 (each of them scored with a threshold from the quiet tiles of the other recordings except itself), the threshold of h comes from the quiet tiles of the 15, and the channel baseline of h comes from the quiet entries of the other recordings of the same day. (One leak, stated: the channel baselines used when scoring the 15 training recordings may contain quiet entries of h; labels of h are not used for any choice.) Grid (32 sets): band {8-200, 2-200 Hz} x LocalWindow {50, 100 channels} x MinSeparation {10, 20 m} x Persist {1, 5} x Baseline {off, on}. Unit/class counts follow `FINAL_RESULTS.md`. The basic detector (v0: whole-piece mean, band 8-200, no baseline, same tile-level rule, same nested thresholds) is scored on exactly the same units. Intervals: bootstrap over RECORDINGS (16 resamples with replacement, 4000 times; pooled rate), and over labelled curves for the single recording tables.

## Step 6: reporting
By group (manipulation+openingclosing; longboard+longboardroad+regularshit; walking/running; cars; fence/construction/plots), by recording and by class: found at all alarms, at first 1, 3, 5; chance for each; alarms per tile; confirmed share; position error; against v0. Quiet tiles for false alarms: the nested threshold's quiet tiles of the held-out recording (leave-one-out false-alarm rate) and the share of tiles with >= 1 alarm among hidden-activity tiles (not an error: they hold real activity). `DETECTOR_ATTEMPTS_MULTI.csv` logs every attempt, also the bad ones (including the full grid result of each held-out recording).

## Step 7: simulation check
Same as `simEvidence.m`: 20 sites x 20 events with one event, and 20 x 20 with TWO events at least 100 m apart. Found with the alarm list against the basic detector with the same threshold rule. The simulation must not get worse (a not-worse = the interval of the difference includes 0 or favours the alarm list); otherwise it is reported.

## Not in scope
No neural network. No change of any default of the library. The result is reported as it is.

## Note added during implementation (still before any score of the study)
* Tracks: candidates in neighbouring blocks within 5 channels are joined; **one empty block between two blocks of a track is allowed** (a digging or walking signal is not present in every 0.5 s block). Unit tests: `tests/test_alarms.m`.
* Without `Threshold`, `dasim.detect(Alarms=true)` returns the `MaxAlarms` strongest tracks (default 5); with a Threshold it returns every track above it.
