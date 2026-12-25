# Part A2.2: hidden activity (unlabelled) found by the mirror correlation
Scripts: `mirrorEnvelopes2.m`, `hiddenActivity.m`, `hiddenCounts.m`, `noiseModelV2.m`; CSV in `results/hidden_*.csv`, `results/noise_model_v2_compare.csv`.

## Test
Real vibration is seen at channel c and at its partner S0 - c (S0 = 1632, 1630 on 6 June), instrument noise is not. Per 8 s piece and channel: correlation of the log band energy (8-200 Hz, 0.1 s bins) between c and the partner (best of S0 - c -1, 0, +1). A channel is **active** if r >= r0 and at least 30 % of the channels within +-25 are above r0 (persistence); r0 = 99th percentile of the correlation with a **wrong mirror sum** (S0 +-40..200, same time bins). A tile (300 channels, one piece) has hidden activity if more than 5 % of its channels are active. Note: the same test with the time-shifted null (first version) gave r0 = 0.40 and 27-50 % active channels in every piece; common fluctuations of all channels at once pass that null; the wrong-S null is stricter (r0 = 0.556) and was kept (both attempts are in the scripts' history).

## Validation
* On the 214 labelled curve x piece cases whose channels are inside the fibre: share of the curve's channels called active **0.77** (null: 0.04); cases with more than 5 % active: **96 %** (null 9 %).
* Wrong-S null in the pieces: 0-0.8 % of channels active (piece level: no piece flagged).
* Not testable for the November recordings (kopani_plot, plot): no channel is active in them, the mirror sum there is not known from the data (the labelled events of that day are too few); their "no hidden activity" is only "not found", not shown.

## Counts (windows with more than 5 % active channels; in brackets: same count with the wrong-S null masks)
| set | with hidden activity |
|---|---|
| old quiet windows (76) | **46 (61 %)** (null 2 = 3 %); dev 35 of 61, locked 11 of 15 |
| matched quiet windows (221) | **183 (83 %)** (null 9 = 4 %) |
| baseline entries (channel, piece) called quiet | **44,373 of 149,084 (30 %)** (null 609 = 0.4 %); by recording 20-54 % (regularshit 54 %, longboardroad 43 %), November recordings 0 |
| the 61 windows of the noise model | **35 (57 %)** |
With labels and hidden activity together, only a small part of the cable is quiet: of the 245 non-edge pieces x tiles without an event, 187 (76 %) have hidden activity. Under the rules of CROSS_BASELINE_RULES2.md the number of quiet tiles is dev 34, seen 4, final 10 (plus the edge pieces never used). That is a limit for the false-alarm threshold; see the rules for how it is handled.

## Noise model estimated again (the Monte Carlo study was NOT rerun, the library default is unchanged)
Four versions from the 61 dev quiet windows of the old model: A old; B mirror-padded band-pass and spectrum (EdgePad); C without the 35 windows with hidden activity (26 left); D both (proposed version 2).
| model | windows | level | noisy fraction | noisy ratio | rms/median q5 / q50 / q95 / q99 | median detector score of its windows |
|---|---|---|---|---|---|---|
| A old | 61 | 30.5 | 0.0078 | 5.49 | 0.53 / 1 / 2.53 / 5.14 | 10.4 |
| B padded | 61 | 28.8 | 0.0075 | 5.39 | 0.55 / 1 / 2.44 / 4.95 | 8.8 |
| C no hidden | 26 | 29.9 | 0.0077 | 5.34 | 0.55 / 1 / 2.30 / 3.73 | 6.9 |
| D both | 26 | 28.5 | 0.0073 | 5.54 | 0.57 / 1 / 2.23 / 3.51 | 6.7 |
Spectrum shape (0-200 Hz): rms difference to A 0.54 dB (B), 0.29 dB (C), 0.41 dB (D). The model parameters hardly move (level -6 %, noisy fraction 0.0078 -> 0.0073, ratio 5.5 -> 5.5, spectrum < 0.6 dB). What changes is the **spread of the real windows**: the upper tail of the per-channel rms (q99) falls from 5.1 to 3.5 times the median, and the median detector score of the real quiet windows from **10.4 to 6.7**: a third of what the windows scored came from edge effect and hidden activity. The old model's simulated windows were compared with those real windows (scores 3x higher in real data than simulated); with the lower real score the gap becomes smaller; not recomputed here.
**Waiting for the decision of the user: whether the library's noise model (and the paper's Monte Carlo that uses it) should use version D. Nothing has been changed.** The model change itself would be small (above), the part that matters is the comparison of real against simulated scores.
