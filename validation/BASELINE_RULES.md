# Rules for the channel baseline (written BEFORE any run of the study)

Baseline documents: `DETECTOR_V2_RULES.md` (options A, B, AB; `Normalize=true`), `MONTE_CARLO_RULES.md`. Nothing from them changes. One attempt: if the baseline does not help, that is the result; no second version.

## Problem and idea
Channels that are always loud (noisy channels, fading points) beat weak events in the score "max of the smoothed energy / median". `Normalize=true` divides each channel by a background learned from the SAME recording; an event that fills the recording raises that background and is hidden.
A real site can be recorded while it is quiet, BEFORE use. `base = dasim.channelBaseline(quietRecordings)` stores the quiet band energy of every channel; `dasim.detect(out, Baseline=base)` divides the band energy of each channel (whole recording, or each block when BlockSeconds is used) by its own quiet level, then scores as before.

## Definition (fixed here, nothing tuned)
* `channelBaseline(q)`: q = one processed recording (`dasim.process`/`importRecording` output with fields dL, z, fs) or a cell array of them (same channels, same rate). E0(c) = mean square of the band-passed dL of channel c over each recording (same band-pass as `detect`, Band = [8 200] Hz); with several recordings E0(c) = MEDIAN over the recordings.
* Floor: E0 is floored at 1 % of the median over channels [ASSUMED, the same as `Normalize`], so that a dead channel cannot divide by about 0.
* `detect(out, Baseline=base)`: Enorm(c) = E(c) / E0(c) (and Eb(c,k) / E0(c) for blocks); score = max over the channels (edges ignored) of the Smooth-point moving mean of Enorm / median(Enorm), the position at that maximum; `hit.E` stays the raw band energy.
* Errors (clear messages, tested): other number of channels, other sampling rate, other band, other channel positions (more than 1 % of the spacing), a baseline that is not from `channelBaseline`, quiet recordings that differ from each other in channels or rate, non-finite data, a recording shorter than 0.5 s or than the band needs.
* Off by default (`Baseline=[]`): default results identical (tests and the gates unchanged).

## Time rule
The quiet recordings never overlap in time with the tested window and the threshold runs: the simulated ones are separate runs with other noise streams (other seeds); the real ones end at least 1 s before the start of the tested window.

## Simulation study (`baselineStudy.m`)
To make "the same site" the simulator gets one option, off by default: `SiteSeed` (default = Seed). The fibre (fading points) and the positions of the noisy channels / the noise-model recording are taken from SiteSeed; the receiver noise, the events and the window values from Seed. Default results unchanged (tested).
* Cells: 3 devices (as in the Monte Carlo: gauge 10 / 10 / 20 m, resolution 10 / 5 / 10 m, spacing 2 / 1 / 2 m, rate 2000 Hz) x 3 conditions: clean; assumed noisy channels (Fraction 0.05, Boost 10, [ASSUMED]); measured noise model (matching device 500 Hz, 1.0209523 m, model from all 13 Brno dev quiet recordings). 40 sites per cell.
* Per site: 3 quiet recordings (4 s) for the baseline; 4 background runs for the thresholds; 4 NEW background runs for the false-alarm check; 10 event runs. Every run has its own Seed, spaced by 10: baseline 1,300,000,000+10i, threshold 1,500,000,000+10i, check 1,700,000,000+10i, events 1,900,000,000+10i, sites 1,100,000,000+10i; all ranges are disjoint, and a site seed is never a run seed.
* Events (random per run): type from sine (a 100 Hz tone that FILLS the whole 4 s recording), walking, running, digging, climbing; position uniform 50-350 m; strength (Coupling) log-uniform 0.05-3; distance of the window 0 km; one event per run.
* Detectors (all at 5 % false alarms, threshold = k-th smallest of the 160 background scores of the cell, k = ceil(161 x 0.95), per detector): `v0` (default); `A` (Normalize, blocks 0.5 s, Pool mean); `B` (blocks 0.5 s, Pool max); `AB` (both); `v0+Base`; `B+Base` (blocks 0.5 s, Pool max, Baseline).
  For the baseline detectors the background and event runs are divided by the baseline of THEIR site; the threshold is one number per cell.
* Out-of-date baseline (conditions with noisy channels only): the baseline of the site is replaced, for a random half of the noisy channels, by the value of a baseline recorded before they became noisy (one extra quiet recording of the same site without noisy channels / model). Thresholds for it are made again from the background runs with this baseline.
* Correct = detected and position within the device limit (20 / 15 / 30 m). Reported: false-alarm rate on the check runs (Wilson), correct-detection rate per cell and overall with Wilson 95 % intervals, by event type (the whole-recording tone and the rest) and by strength (4 bins); paired differences against v0 on the same runs.
* Success criterion fixed now: the baseline "helps" in a condition if the lower bound of its correct-detection rate is above the upper bound of the rate of the best detector without baseline in the same condition; "does not help" if its upper bound is below; otherwise "no clear difference". It is stated per condition, no pooling to hide a loss.

## Real recordings (Brno; `baselineBrno.m`)
Third detector study on the same data; the locked recordings were seen before (twice, in `DETECTOR_V2_RESULTS.md` and in the noise-model work): **the result is a check, not an independent test.**
* Windows: the same 8 s x 300 channels windows as in `detectorStudyV2.m` (cache). For each window the baseline is made from the same 300 channels in the same recording: the quiet stretch of rows before the window start minus 1 s, where no annotated curve (any class folder, `AllFolders=true`) lies within 100 channels of the window's channels; cut into non-overlapping 8 s pieces, the LATEST (up to) three pieces, each treated like a recording (same low-pass and decimation to 500 Hz, mean removed). No piece fits -> the window is LEFT OUT of all detectors, and the number left out is reported by class and role.
* Detectors (same windows for all): v0, A, B, AB, v0+Base, B+Base, each with the quantile rule Q only (threshold = k-th smallest score of the quiet windows of the OTHER recordings of the same role pool, k = ceil((n+1)(1-0.05)), dev: leave-one-recording-out as before; locked: all dev quiet windows; 5 % target). The robust rule R is not used: both rules were compared before and the quantile rule is the fair one here. Nothing is chosen on dev: there is no open choice (block length 0.5 s, 3 pieces, floor 1 %, quantile rule: all fixed above).
* Scoring as in `DETECTOR_V2_RULES.md`: correct = score above the threshold and the position within 10 m of the labelled path; wrong position; missed; false-alarm rate on the quiet windows; AUC. Per class, walking included (5 + 6 events before the left-outs), dev first, then the locked part ONCE.
* If the same windows are left with fewer than 5 per class the class is still printed but marked as too small for any statement.

## What counts as an answer
Simulation: the success criterion above. Real data: only a description (counts with intervals, per class); no claim that the detector works on real recordings.

## Limits
Simulated noisy channels are assumed values; the "out of date" baseline is built by replacing values, not by a second physical change; in the real windows the quiet stretch before an event may not be representative; 8 s pieces are short.
