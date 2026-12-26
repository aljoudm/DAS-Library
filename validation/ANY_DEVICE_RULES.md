# Any-device study: rules (written and committed before the first run)

Question: does the toolbox work for the settings of an instrument that nobody has tried before? Scripts: `validation/anyDevice/` (`adDraw`, `adRunOne`, `adRun`, `adFalseAlarm`, `adSpecial`, `adInvalid`, `adFingerprint`, `adSummary`). Results: `validation/results/anydevice_*.csv`, `validation/ANY_DEVICE_RESULTS.md`.
Nothing in this study tunes a detector, changes a default or changes the physics. A weak event that is not found is not a failure; a clear event at the wrong position is.

## 1. Ranges (B2)
Drawn independently and uniformly (log-uniform where written), fixed seed `RandStream('mt19937ar', Seed=7700001)`, in the order of `adDraw.m`. A range marked A is an assumption: no source found that fixes it.

| setting | range | draw | source |
|---|---|---|---|
| wavelength | 1530-1565 nm | uniform | C band of single-mode fibre systems; A (no source read) |
| fibre length | 200 m - 50 km | log | reviews report "tens of kilometres" for DAS and more than 100 km only with amplification: [Sensors 2019 review](https://pmc.ncbi.nlm.nih.gov/articles/PMC6479340), [Front. Optoelectron. 2021 review](https://link.springer.com/article/10.1007/s13320-021-0619-4); the lower end is A |
| attenuation | 0.17 - 0.35 dB/km | uniform | 0.17-0.19 dB/km is the loss of good single-mode fibre at 1550 nm (patent documents [US 10295733](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/10295733), [US 8849084](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/8849084)); up to 0.35 for installed cable with splices is A |
| group index | 1.44 - 1.48 | uniform | A (range around the index of silica) |
| peak power | 0.01 - 1 W | log | A |
| resolution (pulse) | 1 - 50 m | log | "100 ns pulse gives about 10 m", sub-metre possible (reviews above and [Wikipedia: DAS](https://en.wikipedia.org/wiki/Distributed_acoustic_sensing)); the range is a choice inside this |
| channel spacing | resolution x (0.1 to 1.2), limited to 0.25-10 m and to at least fibre length / 20000 | log | A; values above 1.0 x resolution are drawn on purpose: the toolbox must stop with a message |
| pulse rate | 0.01 - 0.95 of c/(2nL), at least 100 Hz and at most 20 kHz | log | the reviews give "up to kHz over tens of km"; the dependence on length is physics |
| gauge length | 1 - 100 m | log | the reviews say it is chosen from SNR and signal wavelength and give no typical value; A |
| noise | half of the settings: toolbox default noise; half: SNR 0-40 dB at the fibre start | uniform | A |
| event type | one of sine, walking, digging, vehicle, running, climbing, animal | equal | the types of `dasim.event` |
| event position | 80 %: 5-95 % of the fibre; 20 %: within two gauge lengths of one end (a stop with a message is allowed, see 3) | uniform | - |
| width | half: default of the type; half: 1-50 m | log | A |
| coupling | 0.3 - 5 | log | A |
| speed, direction | 40 %: speed 0.5-15 m/s and direction +1 or -1 (movable types only); else 0 | uniform | A |
| duration | 0.5 - 4 s, reduced so that channels x pulses <= 40e6 and to at least 40 pulses (rule, not result) | uniform | - |
| sine frequency | 1 Hz - 0.4 x pulse rate | log | A |

No setting is removed after its result is seen. IDs 1-200 are these draws.

**20 hand-chosen settings (IDs 201-220)**, all other values as in the base setting (1000 m fibre, 1550 nm, 0.2 dB/km, index 1.468, 0.1 W, resolution 10 m, spacing 2 m, 2000 Hz, gauge 20 m, walking at 500 m, 1 s): 201 gauge length = one channel spacing; 202 fibre 60 m (gauge 10 m, resolution 4 m, spacing 1 m); 203 fibre 50 km at 0.95 of the highest allowed pulse rate (spacing 10 m, resolution 20 m); 204 event section touching the first channel (position 2.5 m); 205 event section touching the last channel (997.5 m); 206 two digging events 10 m apart with a gauge of 50 m; 207 pulse rate 0.99 of the limit; 208 pulse rate 100 Hz, vehicle, 4 s; 209 resolution = channel spacing = 2 m; 210 gauge = half of a 400 m fibre; 211 SNR 0 dB; 212 SNR 40 dB; 213 40 km fibre, 0.35 dB/km, 1000 Hz; 214 1 W, resolution 1 m; 215 0.01 W, resolution 50 m; 216 1530 nm; 217 1565 nm; 218 sine at 900 Hz at 2000 Hz pulse rate; 219 walker moving at 15 m/s; 220 digging with coupling 5 and width 3 m.

## 2. Checks for every setting (B3), limits fixed here from theory or resolution
Every recording uses Seed = 5000 + 10 x ID (+ 3 and + 4 for the noise-free runs). Wavelength warnings (`dasim:device:wavelengthNotUpdated`) are expected for wavelengths other than 1550 nm and are recorded.
G, R, dz: gauge length, resolution, channel spacing as the device uses them (G_eff = gauge samples x dz, R_eff = window samples x dz).

| code | check | pass when |
|---|---|---|
| Size | recording and output have the right size | field = channels x pulses with channels = floor(L/dz); dL = (channels - gauge samples) x pulses, single |
| Axes | axes and units | spacing of z = dz, spacing of t = 1/pulse rate, fs = pulse rate, derived values equal the given ones (resolution, gauge, sampling rate = c/(2 n dz)), z within [-R, L] |
| Finite | no NaN or Inf | in field and dL |
| Seed | same seed, same result; other seed, other result | field and dL identical for the same seed; different for seed + 10 |
| Amp | recovered elongation of a known sine | noise-free sine of 5 % of the largest elongation pi/k that the phase carries, section of width G_eff + R_eff + 100 dz (20 dz on a short fibre; not tested if it does not fit on the fibre). In the middle part the strain is uniform, so the recovered amplitude is strain x gauge = A G_eff/W. Pass: median over the middle channels of the ratio (FFT amplitude at the event frequency / expected) within 1 +- (4 x 1.25 x std(ratio)/sqrt(n_eff) + 0.03), n_eff = channels x min(1, dz/R_eff). The spread comes from fading: single channels scatter. |
| Freq | frequency of that sine | the strongest FFT bin of the strongest channel is the event bin +- 1 (frequency = whole cycles per recording, at most 0.1 x pulse rate) |
| Pos | position of the drawn event(s), no noise | `detect` with band 0.5 Hz - 0.45 x pulse rate: distance to the path <= max(G, R) + width/2 + 2 dz (+ 8 dz if the event is within that distance + 8 dz of an end: `detect` leaves 8 channels out at each end). Two events: either one. |
| Power | received power falls at the rate of the attenuation | noise-free mean power per channel (channels beyond z = R), slope of 10 log10 P against z within 4 SE + 2 % of -2 x attenuation (round trip); SE = 5.57 dB/(sqrt(n_eff) std(z)), n_eff as above. `PowInformative` = 1 when the limit is below half of the expected slope (else the test cannot tell a wrong rate from the right one; it is reported, not counted as failed) |
| NoisePow | noise power equals the device's NoisePower | mean power of (noisy - noise-free) over 300 channels x 40 pulses within 1 +- 4/sqrt(channels x pulses) |
| SnrLevel | SNR level | measured SNR (clean power / noise power, same channels) within 4.34 x 4/sqrt(K_eff) + 0.1 dB of dev.SNR - 2 x attenuation x mean distance (K_eff = channels x min(1, dz/R)) |
| SnrP | SNR against peak power | doubling the peak power: +3.01 dB (0 dB when the setting fixes the SNR), within 4.34 x 4 x sqrt(2/(K x pulses)) + 0.1 dB |
| SnrW | SNR against pulse width | doubling the resolution: +6.02 dB (backscatter power grows with the pulse width, noise power with its inverse; 0 dB when the SNR is fixed), within 4.34 x 4 x sqrt(2/K_eff) + 0.1 dB |
| Save | saving and reading back, own formats | a MAT file returns the same recording (field and truth) and `dasim.reproduce` repeats it exactly (only recordings of at most 5e6 samples); `makeDataset` written twice with one seed and read back by `readDataset` gives identical windows, axes and labels, finite, with matching time axis |
| Dascore | DASCore export | `/data`, `/time`, `/distance` read back with `h5read` equal to the recording (data exactly, time within 1e-12 s, distance within 1e-9 m), `dims` = "time,distance" |
| Plot, Quiet, Eval | `plotWaterfall` (invisible), `checkQuiet` (one recording), `evaluate` (one recording, fixed threshold) run without error | no error, result of the right kind |

**Noisy recording with the drawn event(s)** (information, and one failure rule): an event is "clear" when the smoothed band energy (`hit.E` smoothed over `Smooth` channels) inside its zone (path +- limit) is at least 2 x the largest smoothed energy outside its zone (zone widened by width + 2 G), counted over the channels that `detect` searches. A clear event whose detected position is farther than the limit of check Pos is a failure ("clear event at the wrong position"). Not found is not a failure. Detection band for the noisy recording: 8 Hz to min(200 Hz, 0.4 x pulse rate).

**False-alarm check (F).** Subset: the first 20 settings of IDs 1-200, in order of ID, that the rules do not predict to stop, with pulse rate >= 500 Hz and at most 1e6 samples in 0.5 s. Per setting: `calibrateThreshold` (FalseAlarmRate 0.05, 99 runs, 0.5 s), then 200 new quiet recordings (other seeds, spaced by 10). A setting fails when its rate is above 0.157 (= 0.05 + 4 x sqrt(0.05 x 0.95 x (1/99 + 1/200)), calibration and check both noisy). Over the 20 settings (4000 runs) the pooled rate must lie within 0.05 +- 0.024. 99 calibration runs give a threshold that is itself an order statistic: the intervals of single settings are wide.

## 3. What counts as what
* **Correct**: all checks pass, or the toolbox stops with a message that the rules predict from the numbers alone (`adExpectStop`: resolution shorter than channel spacing, pulse rate not below c/(2nL), gauge shorter than one channel, fibre too short for gauge and pulse; and, when a drawn event is partly outside the fibre or a recording is too large for the memory limit, `dasim:event:outsideFiber`, `dasim:device:memory`). The message is read by me and must say what is wrong and what to do.
* **Stopped with a clear message**: one of the above. Counted separately.
* **Failed**: a stop that is not predicted, no stop where one is predicted, an error that is not from the toolbox, a check that fails, a result with NaN or Inf, or a clear event at the wrong position.
* **Silent wrong number**: a wrong result with no warning and no error (B4). Counted separately.

## 4. B4: looked for on purpose (`adSpecial`, `adInvalid`)
S1 elongation 0.3, 0.9, 1.1, 1.5, 3 and 10 x the limit pi/k (noise-free); S2 vibration at 300, 450, 550, 700, 900, 1100 Hz at 1000 Hz pulse rate, and a digging event (ring tone 120 Hz) at 150 Hz pulse rate; S3 four combinations of gauge length and width (gauge much longer or shorter than the event); S4 100 nm vibrations at 3 Hz, 300 Hz and 450 Hz with the default band 8-200 Hz and a calibrated threshold. A case is a silent wrong number when the recovered value is wrong by more than 10 % (frequency: more than 1 Hz; position: more than 30 m) and there is no warning and, for S4, `hit.detected` does not tell the user that nothing was detected. `adInvalid` lists 71 invalid or impossible inputs (wrong sign, wrong unit by a factor of 1000, text instead of a number, vectors, NaN, contradictions, impossible combinations, wrong function inputs). Each is classified STOP (dasim message), STOP (other MATLAB message), WARN or SILENT; messages are read.

## 5. If an error is found (B5)
Only a real error of the toolbox is corrected (wrong number without message, missing or unclear message, crash, wrong result). Before the first run `adFingerprint` stores a hash of the results of 30 fixed calls (the three published devices, events, detect, calibrate, alarms, dataset) in `results/anydevice_fingerprint_before.csv`; after every correction the fingerprint is computed again and must be identical, and the full test suite must pass. A correction needs a test that fails before it and passes after it. After the corrections the whole study is run again with the same settings; the first rate and the final rate are both reported, with Wilson intervals. If a correction would change a published number, part B stops and `main` stays unchanged.

## 6. Not tested (decided before the run)
Real instruments; vendor file formats; frequency-dependent noise models; the dependence of the backscatter coefficient on wavelength (the toolbox warns that it is not updated); polarisation fading; non-uniform fibre (splices, connectors); recordings longer than 4 s or larger than 40e6 samples; the detectors of the validation studies (only the default `detect`); run time.

## 7. Amendments before the second run (the first run used sections 1-6 unchanged)
The first run showed five places where a check of this document, not the toolbox, was wrong. They are changed for the second run; the verdicts of the first rules are kept as columns `cFreqV1`, `cPosV1`, `cPowerV1` and `TooShort`, so that the second run can also be judged by the first rules (`adSummary`).
1. **Pos**: not applicable when the whole event (every point of its path) lies within 8 dz + (G_eff + R_eff)/2 of an end. `dasim.detect` leaves 8 channels out at each end (documented), so an event there has no energy in the searched channels and the returned position is meaningless.
2. **Freq**: the bin with the largest summed spectrum of the middle channels (a single channel in a fade carries harmonics: ID 131).
3. **Power**: channels that receive exactly zero power are left out of the fit and counted (`ZeroChannels`); in the first run 26 fits gave NaN because of them. They occur when the resolution holds fewer than about 10 scatterers (the toolbox now warns, see 8).
4. **Too short**: a recording with fewer than 17 channels after the gauge cannot be searched by `detect` (it stops with `dasim:detect:tooFewChannels`, a clear message): Pos, Plot and Eval are not applicable then; SnrW and SnrP are not applicable when fewer than 20 channels remain.
5. Nothing else changes: ranges, seeds, limits and the 220 settings are the same.

## 8. Corrections made between the runs (B5)
Each has a test in `tests/test_anydevice.m` that failed on the toolbox of the first run. Warnings and errors only; no number of any result changes (fingerprint, section 5: `results/anydevice_fingerprint_after.csv` equals `..._before.csv` in all 30 calls).
* `dasim.simulate` warns `dasim:simulate:phaseBeyondLimit` when the elongation over one gauge length of an event exceeds pi/k (before: silently wrong values).
* `dasim.simulate` warns `dasim:simulate:aboveNyquist` when a tone of an event (sine frequency, ring, engine or sway frequency) is at or above half the pulse rate (before: aliased silently).
* `dasim.device` warns `dasim:device:fewScatterers` when a resolution cell holds fewer than 10 scatterers (before: channels with zero light, silently); stops with `dasim:device:badValue` for a wavelength outside 0.4-2.5 micrometres and a group index of 1 or less (or above 2.5); warns `dasim:device:implausible` for attenuation above 1 dB/km, peak power above 10 W and a sampling rate above 10 GHz (these limits are assumptions, A).
* Messages that did not say what to do now do (`fiberTooShort`, `gaugeTooShort`, `outsideFiber`, sine parameters); `simulate`, `plotWaterfall`, `comparePath` and `detect(Band=...)` stop with a `dasim:` message instead of a generic MATLAB one.
