# Several events at once: results (rules: MULTI_ALARM_RULES.md, written before any score)

Data: the 16 Brno recordings, 207 units (curve x piece x copy); tile pipeline of `FINAL_RESULTS.md`. "Found" = an alarm within 10 m of the path of the event at its block (plus or minus 1 s). Chance level of K alarms = 1 - (1 - p)^K averaged over units, p = share of allowed channels within 10 m of the path.
**All 16 recordings had been seen during development.** The options were chosen by leave-one-recording-out (the options of a held-out recording were chosen on the other 15), but no recording is unseen, and the baseline of the chosen option 29 was not used (no baseline for 14 of 16 held-outs).

## Step 1: why does the one-answer detector (v0) miss moving events?
Of the 207 units, v0 found 83 (leave-one-recording-out thresholds). Of the 124 missed: the answer was a **different labelled event** in 27; **unlabelled activity** (people, cars, other things not in the labels) in 88; a single **loud channel** in 4; **weak or not explained** in 5. By recording, regularshit 19 of 21 and walking 18 of 19 misses are unlabelled activity. Missed with the detector in a wrong place: 81; missed without any detection: 43. So a single answer fails mostly because something else is louder: the recordings are not "one event and silence" (the lesson of tutorial 3).

## Step 2: alarm list (option 29: band 2-200 Hz, local window 100 channels, separation 20 m, persist 1)
| group | units | recordings | alarms per tile | first alarm | first 3 | all alarms | chance (first 3) | v0 (one answer) |
|---|---|---|---|---|---|---|---|---|
| all | 207 | 16 | 2.68 | 0.42 | 0.61 (over recordings 0.41-0.77) | 0.65 (0.43-0.83) | 0.31 | 0.40 (0.22-0.60) |
| A manipulation + opening/closing | 41 | 2 | 5.0 | 0.44 | 0.76 | 0.95 | 0.39 | 0.88 |
| B longboard, longboard road, regular | 41 | 3 | 0.93 | 0.20 | 0.20 | 0.20 | 0.17 | 0.10 |
| C walking + running | 61 | 3 | 3.16 | 0.59 | 0.87 | 0.89 | 0.32 | 0.31 |
| D cars | 37 | 4 | 2.11 | 0.27 | 0.51 | 0.51 | 0.32 | 0.30 |
| E fence, plots, construction | 27 | 4 | 1.52 | 0.52 | 0.56 | 0.56 | 0.37 | 0.48 |

Per recording and class: `results/multi_summary.csv`; units: `results/multi_units.csv`. Intervals over recordings are wide when a group has few recordings (B and E contain recordings with 0 and 1.00). **Set A is better with one answer (0.88) than with three alarms (0.76):** the alarm list does not help where tampering is the strongest signal. In **set B the alarm list is not above chance** (0.20 against 0.17).
False alarms: at the nested threshold 0-6 % of the quiet tiles raise an alarm in 9 of the 10 recordings that have quiet tiles (6.4 % = 3 of 47 tiles in the recording "auto"; the other 8 have 0 of 2 to 31 tiles). **Exception: the recording "plot": 4 of 8 quiet tiles (0.50) raise an alarm.** Cause: not known. What is known: when "plot" was held out, the nested choice of the setting picked option 25 (all other held-out recordings picked 27 or 29), so its threshold came from a different setting and from the other recordings only; the 8 quiet tiles of "plot" were not examined one by one. The threshold was not changed (`results/multi_quiet_false_alarms.csv`). With 8 tiles the interval is wide (about 0.22-0.78).

## Step 3: are the extra alarms real? (mirror copy)
The cable returns along its own route, so an event at channel c is seen again at S0 - c. An alarm is "confirmed" if the partner channel shows a score of at least half the threshold (blocks plus or minus 1). Labelled alarms: 98.3 % confirmed (287 of 292). **Unlabelled alarms: 87.9 % (518 of 589).** A wrong sum (S0 + 37) confirms 29.1 % and 24.7 %, a wrong sum (S0 - 61) 10.7 % and 9.9 %. So most unlabelled alarms are real vibration that nobody labelled, not noise. For the score this means that "false" alarms counted on event tiles are partly true events.

## Simulation check (must not get worse)
20 sites x 20 runs, one event: found 0.883 (0.847-0.910) with the alarm list against 0.825 (v0) and 0.880 (B) with one answer, false alarms on the check halves 4 % at all. Two events: any of the two found 0.91 (0.888-0.928), both found 0.83; with three alarms 0.86; chance 0.15 (all alarms) and 0.13 (three). The one-answer detector can find only one of the two events (0.98 for one of them). Files `results/sim_alarms_basic.csv`, `results/sim_alarms_list.csv`.

## Doubts
1. All 16 recordings were seen; the nested choice limits, but does not remove, the leak. 2. The chance level is lenient for many alarms (1 - (1-p)^K grows with K); the first alarm (0.42) is the cleanest figure. 3. The labels are incomplete: the "misses" in Step 1 include real events. 4. The mirror judge confirms vibration, not the kind of event. 5. One cable, one interrogator. All 32 options tried: `DETECTOR_ATTEMPTS_MULTI.csv`.
