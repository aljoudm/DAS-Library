# Large simulated study: results (rules: LARGE_STUDY_RULES.md, written before the run)

4800 event rows = 2400 event runs (8 event types, 3 devices, 5 strengths, noisy channels off and on, 10 runs per case, random positions 50-350 m, seeds spaced by 10) x 2 detectors,
plus 1200 background runs for the thresholds and 1200 NEW background runs for the false alarms (200 per device and noise state, disjoint seed ranges). No run failed. The whole study took about 1 hour; no reduction of the runs was needed.
Separate from the 180-run and 162-run gates (unchanged). Files: `results/large_study_*.csv` (runs, background, summaries by event, device and case, failure point), figures `figures/large_study_detection_rate.png` and `figures/large_study_position_error.png` (300 dpi).
Detectors: "default" (threshold = the 95 % order statistic of 200 background scores) and "B+R" (0.5 s blocks, robust threshold). Correct = score above the threshold and the distance to the true path within the device limit (20 / 15 / 30 m).

## False alarms on new background runs (target 5 % per 4-s recording; 200 runs per row)
| device | noisy channels | default | B+R |
|---|---|---|---|
| 1 | off | 0.0 % (0-1.9) | 7.0 % (4.2-11) |
| 1 | on | 7.5 % (4.6-12) | 9.5 % (6.2-14) |
| 2 | off | 6.0 % (3.5-10) | 11.0 % (7.4-16) |
| 2 | on | 1.0 % (0.3-3.6) | 5.5 % (3.1-9.6) |
| 3 | off | 8.5 % (5.4-13) | 11.5 % (7.8-17) |
| 3 | on | 6.5 % (3.8-11) | 8.0 % (5.0-13) |
The target is not met exactly by either rule: B+R is above 5 % in all six rows (5.5-11.5 %); the default is between 0 and 8.5 %. The robust rule is not exact (stated in the rules).

## Detection rate against strength (all events and devices pooled, 240 runs per strength and noise state)
| strength (Coupling) | 0.02 | 0.05 | 0.1 | 0.3 | 1 |
|---|---|---|---|---|---|
| default, noisy channels off | 0.8 % | 6.2 % | 18.8 % | 71.3 % | 100 % |
| B+R, noisy channels off | 5.4 % | 15.0 % | 35.0 % | 100 % | 100 % |
| default, noisy channels on | 0.8 % | 0 % | 0 % | 4.6 % | 37.5 % |
| B+R, noisy channels on | 1.3 % | 0 % | 0.4 % | 10.8 % | 58.3 % |
At the weakest strengths most "correct" are chance hits of the position within the limit after a false alarm, not detections of the event (the rate is about the false-alarm rate times the fraction of the fibre inside the limit).

## Where it starts to fail (weakest strength from which the rate is at least 90 % at that and every stronger level; pooled devices, n = 30 per level)
| event | default, clean | B+R, clean | default, noisy | B+R, noisy |
|---|---|---|---|---|
| static walking | 1 | 0.3 | never | never |
| static running | 0.3 | 0.3 | never | never |
| static digging | 0.3 | 0.3 | never | never |
| static climbing | 1 | 0.3 | never | never |
| static vehicle | 1 | 0.3 | never | never |
| moving walking | 1 | 0.3 | never | never |
| moving running | 0.3 | 0.3 | never | never |
| moving vehicle | 0.3 | **0.05** | 1 | 1 |
("never" = below 90 % even at Coupling 1; with noisy channels at Coupling 1 the default reaches 7-50 % and B+R 33-83 % depending on the event.)
Clean fibre: from Coupling 0.3 up B+R detects 100 % of all event types; the default needs Coupling 1 for walking, climbing and vehicle (static).
**With the assumed noisy channels (5 % of the channels, noise x10), neither detector reaches 90 % for most events even at the default amplitude** (Coupling 1: default 90/240 = 37.5 %, B+R 140/240 = 58.3 %); a few runs per device give the best case, device 3 B+R 76/80 = 95 % (88-98 %) at Coupling 1, device 2 only 18/80 = 22.5 % (15-33 %).
The failure is mostly a missed event (the threshold rises to 126-368 because the noisy channels give loud background); wrong positions are few (about 3-4 of 240 at Coupling 1).

## Position error (distance to the true path)
Clean fibre, strength 0.3 and 1, B+R: median 0.3-1.6 m, 95th percentile 3.3-6.0 m, maximum 7.1-10.6 m on every device, 80 of 80 runs correct on each (95 % interval 95-100 %); intervals of the median and 95th percentile per case are in `large_study_summary_*.csv`.
Default, clean: same at strength 1; at strength 0.3 devices 1 and 2 have 43/80 and 48/80 correct and a 95th percentile of 15 and 176 m (misses and positions of noise peaks), maximum 262-281 m.
Over the detections at strength >= 0.3 on a clean fibre: default n = 413, median 0.48 m, 95th percentile 4.4 m, maximum 262 m (19 wrong positions in all); B+R n = 480, median 0.69 m, 95th percentile 5.3 m, maximum 10.6 m (45 wrong positions in all, mostly at the weak strengths).
With noisy channels and a detection at strength >= 0.3: 95th percentile 65 m (default) and 41 m (B+R): the loudest noisy channel is often the detected position, up to 230 m away.
Moving events on a clean fibre, B+R, strength >= 0.3: 180/180 within the limit of the path.

## Summary
- Clean fibre: both detectors locate events within 10 m at and above Coupling 1 (default) or 0.3 (B+R); B+R gains about one strength step (a factor 3 in amplitude) at an equal or higher false-alarm rate.
- Weak events (Coupling 0.1 and below) are not detected by either, as expected from the noise floor of these devices.
- With fixed noisy channels the detection collapses (37-58 % at the default amplitude): the detectors have no answer to loud fixed channels; the real data have them, which is consistent with the Brno result. This is not fixed here.
- Limits: one fibre length and duration; the 5 % target is per 4-s recording; strength is an amplitude factor, not an SNR; noisy-channel values are assumed; 10 runs per case, so a single case has wide intervals (pooled tables are tighter).
