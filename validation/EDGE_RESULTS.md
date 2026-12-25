# Part A2.1: edge effect of the band-pass on cut pieces
Scripts: `crossSlab.m`, `crossExtract2.m` (pieces read with 2 s more on both sides), `+dasim/+internal/bandpassPadded.m`, option `EdgePad` of `dasim.detect`, `dasim.channelBaseline`, `dasim.noiseFromRecording` (all off by default; tests `tests/test_edgepad.m`).

## The horizontal lines are artefacts of the cut
Energy of the 8-200 Hz band in 16 blocks of 0.5 s, per channel divided by its median over the blocks, then the median over channels 400-1000, mean over the pieces of one recording (auto, 14 pieces):
| cuts | first block | middle blocks | last block |
|---|---|---|---|
| cut at 0 s (as before), band-pass of the 8 s piece | **1.18** | 0.99-1.00 | **1.17** |
| cuts moved by 4 s | 1.16 | 0.99-1.01 | 1.17 |
| 2 s real data on both sides, band-pass of the padded record, central part kept | **1.00** | 0.99-1.01 | **1.00** |
| unpadded cut, same pieces as the line above | 1.19 | 0.99-1.00 | 1.18 |
With the cuts moved by 4 s the excess moves with the cuts (it is at the first and last block of the new pieces), and it is gone when the 2 s extra data is read: it is an artefact of the periodic FFT band-pass (a drift between the first and last sample becomes a jump), about +18 % energy in the end blocks over all channels.

## How often the winning block is the first or the last one (old 131 windows, B = BlockSeconds 0.5, Pool max; chance 2 of 16 = 12.5 %)
| | event windows (55) | quiet windows (76) | simulated white noise (40 runs) |
|---|---|---|---|
| unpadded (as before) | 15 (27 %) | **29 (38 %)** | 4 (10 %) |
| `EdgePad=true` (mirror reflection of 1 s) | 15 (27 %) | **10 (13 %)** | 3 (8 %) |
In quiet windows the artefact decided the winning block in about 3 of 8 cases. It makes the short-window detectors score quiet windows higher, which raises thresholds. Event windows are not changed: their winning block is at an end in 27 % of the cases also with padding (the labelled event is cut at the edge of the window in some cases; not an artefact, but it does mean the windows around moving events are not centred). Simulated white noise has no drift: no effect there (10 % vs 8 %); the test file builds a drift and shows the effect (`testDriftWinsTheLastBlockOnlyWithoutPadding`).

## Attempts
1. Odd reflection (2 x(1) - x(k)) first: 48 % of the white-noise runs chose the first or last block (worse than none; the reflection doubles the noise near the ends) -> **rejected**.
2. Mirror (even) reflection: as in the table -> **kept**, option `EdgePad`, default false.
In the studies from now on (CROSS_BASELINE_RULES2.md): 2 s real data on both sides; at the start/end of a recording the same mirror reflection.

## What changes in the paper
Not any stored number (defaults are unchanged). Results that used the short-window detectors on 8 s pieces or windows (detector studies B, +Base, cross-recording study) have thresholds from quiet windows inflated by this artefact; they are replaced by the new test. Results with the whole-recording mean (v0) are less affected (the end blocks are 2 of 16 of the mean).
