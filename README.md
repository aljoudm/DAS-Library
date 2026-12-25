# DAS-Library

MATLAB library that simulates phase-sensitive OTDR (distributed acoustic sensing, DAS) recordings of
intrusion events, finds the events, and exports labelled data. Namespace: `+dasim`.
Base MATLAB only (no toolboxes). Version 0.1.

The library does not control or replace an interrogator: it simulates one, and it reads recordings that an interrogator has made.

It wraps and cleans two research codes (a phase-OTDR engine and a detection chain) without changing their
physics: with the same parameters and seed the result is identical to the original engine (checked by a test).

## Install

Copy the folder and add it to the path (the folder that contains `+dasim`). In MATLAB, go to that folder and run (or give the full path of the folder instead of `pwd`; quote it if it has spaces):

```matlab
addpath(pwd)
```

Developed and tested on MATLAB R2026a (Windows) only. The code uses `arguments` blocks and name=value calls,
so it needs a recent release. No toolbox is needed; a test checks this.

## Short example

```matlab
dev = dasim.device("generic", FiberLength=2000, PulseRate=2000);   % see profiles/generic.json
ev  = dasim.event("walking", Position=800);
rec = dasim.simulate(dev, ev, Duration=2, Seed=1);                  % rec.field, rec.z, rec.t, rec.truth
out = dasim.process(rec);                                           % out.dL, out.z, out.t
hit = dasim.detect(out);                                            % hit.position, hit.score
dasim.plotWaterfall(out, hit)
```

Positions are distances along the fibre in metres. The shortest first run is `examples/ex00_start_here.m` (about 10 seconds); a complete script is `examples/ex01_first_event.m`; `dasim.about()` lists the functions and where to start.

## Functions

| function | what it does |
|---|---|
| `dasim.device` | Interrogator and fibre parameters from a profile (default `generic`); every default carries a tag |
| `dasim.fiber` | Random Rayleigh scatterers of the fibre |
| `dasim.event` | Specification of an event (type, position, width, coupling, optional waveform parameters, optional `Speed`/`Direction`) |
| `dasim.simulate` | Coherent phi-OTDR recording (waterfall) with zero or more events |
| `dasim.process` | Recovers the elongation dL(z,t); position axis corrected by the pulse-kernel delay |
| `dasim.detect` | Strongest event: position and score; optional `Threshold` |
| `dasim.comparePath` | Detected position against the true path of an event (moving or not) |
| `dasim.calibrateThreshold` | Threshold for a chosen false-alarm rate from background-only runs |
| `dasim.plotWaterfall` | Waterfall and band energy per channel |
| `dasim.channelBaseline` | Quiet level of every channel from earlier quiet recordings, for `dasim.detect(out, Baseline=base)` (off by default) |
| `dasim.about` | Version, the functions with one line each, where to start |
| `dasim.importRecording` | A real recording (matrix or HDF5 dataset) in the structure of `dasim.process`; unknown gauge or units are stored as "unknown" |
| `dasim.noiseFromRecording` | Noise model measured from a quiet recording; `dasim.simulate(..., NoiseModel=nm)` uses it |
| `dasim.makeDataset`, `dasim.readDataset` | Labelled windows (HDF5 + CSV) |

Event types: sine (calibration), walking, running, digging, climbing, vehicle, vehicle_static, animal, background, custom.

**Moving events** (`Speed` in m/s, default 0; `Direction` +1 or -1). The source is at x(t) = Position + Direction*Speed*(t - T/2); Position is where it is
at mid-recording. Walking, running and animal: every step is its own impact at the position the walker has at that moment (the stride is
Speed*StepInterval). Vehicle with `Speed > 0`: a section (4 m wide by default) with broadband noise whose power falls with frequency plus a weak engine tone,
moving along the fibre; a channel sees it for about (Width + GaugeLength)/Speed. `Speed = 0` gives exactly the old result (the match with the
original engine is unchanged); a vehicle with `Speed = 0` and `vehicle_static` are the old, static vehicle (not validated). The event may leave
the fibre during the recording. `rec.truth(i).Path` is the position against time. `dasim.detect` still returns ONE position (the channel with
the largest energy over the whole recording): for a moving source that is a point of its path, not its position at a given time
(`dasim.comparePath` gives the distance to the path and to the mid-recording position).

```matlab
dev = dasim.device("generic", FiberLength=2000, PulseRate=2000);
rec = dasim.simulate(dev, dasim.event("vehicle", Position=75, Speed=10), Duration=6);
hit = dasim.detect(dasim.process(rec));   c = dasim.comparePath(hit, rec.truth);   % c.InsidePathRange, c.DistanceToPath
```

## Device table (profile `generic`)

Every value has a tag: `[TYPICAL: source]` (a published fibre data sheet), `[ASSUMED]` (an engineering assumption,
no source verified) or `[SIM SETTING]` (a choice of the simulation). Change any of them with `dasim.device("generic", Name=Value)`
or with your own profile file (`profiles/template.json`). No interrogator data sheet is used.

| parameter | value | unit | tag |
|---|---|---|---|
| Wavelength | 1550e-9 | m | ASSUMED |
| FiberLength | 20000 | m | SIM SETTING |
| Attenuation | 0.2 | dB/km | ASSUMED |
| GroupIndex | 1.4682 | - | TYPICAL: Corning SMF-28 Ultra, PI-1424 (1550 nm) |
| PeakPower | 0.1 | W | ASSUMED |
| Resolution | 10 | m | ASSUMED |
| ChannelSpacing | 2 | m | ASSUMED |
| PulseRate | 2000 | Hz | SIM SETTING |
| GaugeLength | 20 | m | ASSUMED |
| BackscatterCoefficient | -82 | dB | TYPICAL: Corning SMF-28 Ultra, PI-1424 (1550 nm) |
| NoiseRefPower, NoiseRefBandwidth | 2e-10 W, 1e8 Hz | | ASSUMED |
| StrainOpticFactor | 0.78 | - | ASSUMED |
| ScatterersPerMetre, PulseShape, Oversampling | 5, rect, 4 | | SIM SETTING |
| DefaultDuration | 2 | s | SIM SETTING |
| MemoryFactor, MemoryLimitGB | 4.5, 8 | | SIM SETTING (factor measured) |

GroupIndex and BackscatterCoefficient hold at 1550 nm only: changing `Wavelength` gives a warning.

## Detection with a threshold

`dasim.detect(out)` always returns the strongest position, even for a fibre at rest; `hit.detected` is then empty, never true.
To get a yes/no answer, calibrate a threshold on background-only recordings for a false-alarm rate you choose
(a probability per recording, not per hour):

```matlab
dev = dasim.device("generic", FiberLength=400, PulseRate=2000);
out = dasim.process(dasim.simulate(dev, dasim.event("walking", Position=150, Coupling=3), Duration=2, Seed=1));
cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.001, NumRuns=999, Duration=2);   % at least ceil(1/0.001)-1 = 999 runs
hit = dasim.detect(out, Threshold=cal.Threshold);                            % hit.detected is true or false
```

A rate of 1/x needs at least x-1 background runs for the threshold, and about 3x new background runs to verify it
(rule of three). The threshold holds only for the same device, Duration, StartDistance and detect options.

**Choose the target for continuous use.** A false-alarm rate of 5 % per 2 s recording means 43,200 recordings a day
x 5 % = about **2,160 false alarms per day** of continuous use. Real use needs a much lower target: one false alarm a day
is about 2.3e-5 per recording, which needs at least 43,200 calibration runs. In our check (generic device, 400 m,
5 % target, 199 calibration runs, 300 new background runs) 6.7 % were false alarms (95 % interval 4.4-10.1 %), and every
one of 360 events with random position and coupling was found; this is only a check of the code, not a performance claim.

### Options for real recordings (off by default)
`dasim.detect(out, BlockSeconds=0.5, Pool="max")` scores 0.5 s blocks and takes the best block; `Normalize=true` divides each channel by its own median block energy (it can hide an event that fills the
whole recording); `dasim.calibrateThreshold(..., Rule="robust")` sets the threshold from the median and MAD of ln(score); `dasim.simulate(..., NoisyChannels=struct(Fraction=0.05, Boost=10))` adds fixed noisy channels
(values assumed). On the Brno recordings (validation/DETECTOR_V2_RESULTS.md) blocks + robust threshold found 15 of 31 dev events (default: 7) and 12 of 24 on the locked check (default: 3), but the false-alarm rate on
15 locked quiet windows was 20 %, not the 5 % aimed at; walking is still not detected (0 of 11 on dev and locked together). Normalisation did not help. The default is unchanged.

**Channel baseline** (off by default). `base = dasim.channelBaseline(quietRecordings)` stores the quiet level of every channel from recordings made BEFORE use; `dasim.detect(out, Baseline=base)` divides each channel by its own quiet level (clear errors if channels, sampling rate, band or positions differ). On simulated sites with 5 % false alarms for every detector it raised the correct-detection rate from 75 to 99.8 % (clean fibre), from 20 to 76 % (assumed noisy channels) and from 42 to 94 % (measured noise model); with a baseline that was out of date for half of the noisy channels it fell to 41-59 %: below the best detector without baseline in three of four cases, and in the fourth (measured noise model, B + baseline 59.3 % [56.4-62.0] against 61.4 % [58.6-64.1]) no clear difference (validation/BASELINE_RESULTS.md). Conditions: 400 m window, distance 0 km, 4 s recordings, 1200 event runs per condition. 5 % false alarms is the target; on new background runs the rate was 0.6-10.0 % per cell. The simulated baseline is as fresh as possible, so these numbers are an upper limit. On the Brno recordings it could not be tested: only 5 of 31 dev events (all vehicles) and 0 of 24 locked events have an earlier quiet part of the same channels in the same recording; walking has none. Not claimed: that it works on real recordings.

Where the windows lie on the cable (a limit of the false-alarm rates and of the AUC): 57 of the 76 quiet windows start at channel 600 or beyond, but only 6 of the 55 event windows do, so thresholds and false-alarm rates were measured mostly on another part of the cable than the events (checked from `validation/results/detector_windows.csv`). Fixed channels also win in different recordings (for example channel 53 and channels 91-99): 10 of the 11 walking events have their maximum in the wrong place. Follow-up study (validation/CROSS_BASELINE_RESULTS.md, exploratory, fourth study on the same data): a baseline from OTHER recordings of the same day, with thresholds taken from quiet windows at the part of the cable where the events are, found 0 of 29 dev and 0 of 22 locked events (with every detector, band and a line-following score); with thresholds from the old quiet windows the baseline made detection worse. In simulation the line-following score was not better than the block detector. Same-day channel levels correlate (rank 0.75) much more than levels of different days (0.16).

### Same code on simulated and real recordings
```matlab
dev = dasim.device("generic", FiberLength=400, PulseRate=2000);   ev = dasim.event("running", Position=150, Coupling=3);
out = dasim.process(dasim.simulate(dev, ev, Duration=8, Seed=7));          % source line 1: simulated
X = double(out.dL);   if isfile("demo.h5"), delete("demo.h5"); end;   h5create("demo.h5", "/data", size(X));   h5write("demo.h5", "/data", X);   % a stand-in file for this demo: use your own HDF5 file instead
out = dasim.importRecording("demo.h5", Dataset="/data", SamplingRate=2000, ChannelSpacing=2);   % source line 2: a recording from a file (for a real one add Decimate=...)
hit = dasim.detect(out);   dasim.plotWaterfall(out, hit)                    % identical for both
```
`examples/ex03_same_code_two_sources.m` runs this with a recording of the public Brno dataset (you download the file). Unit and gauge of that dataset are unknown and stay "unknown";
the detector score is a ratio and needs neither. `dasim.calibrateThreshold([], Background={out1, out2, ...}, FalseAlarmRate=0.1)` takes the threshold from quiet imported recordings.

**Noise model.** `nm = dasim.noiseFromRecording(quietOut)` measures the spectrum shape and the fixed noisy channels (found inside each recording) of quiet recordings; `dasim.simulate(dev, ev, NoiseModel=nm)` uses them. Estimated from the Brno dev quiet windows
and compared with quiet windows of other dev recordings (validation/NOISE_MODEL_RESULTS.md): the spectrum shape and the spread of the channel level agree within the rules written beforehand (1.6 dB; level spread within a factor 1.4 at every quantile), the detector scores of the simulated quiet windows do not
(median 35 against 10 in a leave-one-recording-out check). The model works only for a device with the same pulse rate and channel spacing as the recording: `AdaptNoise` to a slower rate or a coarser spacing failed its check on real data and is locked. A first version that copied the whole spread of the level did not agree and was replaced, with the change documented. What the model cannot separate (unlabelled activity, noise moving along the fibre) is listed in the help of the function.

## Labelled data

```matlab
dev  = dasim.device("generic", FiberLength=300, PulseRate=2000);
info = dasim.makeDataset(dev, "data/set1.h5", WindowsPerClass=10, Seed=1);   % data/set1.h5 + data/set1.csv
D    = dasim.readDataset("data/set1.h5");                                % D.dL (window x time x channel), D.t, D.z, D.labels
```

Eight classes: walking, running, digging, climbing, vehicle, animal, background (environmental noise) and rest (no event).
Seed, position, coupling and StartDistance change from window to window and are written to the CSV
(id, window, class, position_m, source_position_m, snr_db, coupling, start_distance_m, seed, profile, split) together with the
waveform parameters drawn for the window (step_interval_s, ring_hz, decay_s, sway_hz, vehicle_speed_ms, engine_hz, spectral_slope)
and the movement (speed_ms, direction). Walking, running and vehicle move by default (`Moving=true`; speed drawn from the range measured on the
labels of the Brno dev recordings, `[MEASURED: Brno labels]`); `Moving=false` keeps every source in place as in version 0.1. position_m is the
source position at the middle of the window.
The split column (train / validation / test) is made per class; every window has its own seed, so no fibre is in two splits.
HDF5: `/dL` (window x time x channel, metres), `/t`, `/z`. A very small sample (24 windows, 2 MB) is in `data/sample`;
larger data sets are not committed (`data/` is ignored by git except the sample).

**The labels come from simulated waveforms.** Walking, digging and vehicle are model assumptions of the original
simulator; running, climbing, animal and background are assumed, with no source (see `dasim.event`).
Natural variation (step interval, ring frequency, decay time, vehicle speed, engine frequency) is drawn per window from
ranges that overlap between similar classes; **all these ranges are [ASSUMED], with no source**. So are the coupling spread
(sigma 0.4) and the range of StartDistance (0-10 km). `Variation=false` in `dasim.makeDataset` gives the fixed values; in
`dasim.event` variation is off unless you pass `Params`.
A classifier trained on this data has not seen real recordings.

Data check, not a result: with fixed waveform parameters a rule that only uses the peak frequency (nearest class median)
labels 96.3 % of held-out windows correctly (six intrusion classes, chance 16.7 %), which would make a classifier circular;
with the natural variation on it gets 46.3 % (49.1 % before the walking ring range was changed to 8-39 Hz). Run `tests/slow/test_peak_frequency_rule.m` to repeat it. This does not
mean the classes are hard to separate by other means.

## Validation against real recordings

Compared with the public Brno DAS dataset (Tomasov et al. 2025, doi 10.1038/s41597-025-05088-4, CC BY) using features that do not depend on
the instrument scale; code, tables and figures are in `validation/` (the recordings are not). Another interrogator, another site (a telecom cable buried
about 1 m deep beside a pavement) and few recordings: this is a check, not a proof.

| class | status | summary |
|---|---|---|
| walking | partly validated (moving walker added: footsteps follow the path, features unchanged) | step interval, burst width, spectrum centroid and slope match; the ring frequency was too high, so the data-set range is now 8-39 Hz `[FITTED: Brno, 6 events; checked on 5]`. Spatial width does not match (real 1-3 m, simulated 6-22 m; depends on the assumed gauge length) |
| running | not changed | one recording; step interval matches, the rest is too uncertain to change |
| vehicle, `Speed=0` or `vehicle_static` | **not validated** | passage time and spectrum are wrong (the source does not move) |
| vehicle, moving (`Speed>0`) | partly validated, **tuned on the dev recordings** | passage time, peak frequency and spectrum slope now fall inside the real range of the dev events; spatial width does not match (depends on the assumed gauge length); the 2 held-out events had been looked at, so they are not an independent test (`validation/README.md`) |
| climbing | **not validated** | the dataset's fence class mixes climbing and knocking; no climbing event could be identified |
| digging | **not validated** | the dataset's construction recording is machine work, not hand digging |
| animal, background | not tested | no real data |

Not tested: other sites and instruments, detection performance on real recordings, the effect of the 8 Hz lower limit (real walking has most of its
energy below 8 Hz; see `validation/README.md`), polarization and laser-noise effects (not modelled).

## Limits (version 0.1)

- One fibre, one event per detection; `detect` returns only the strongest event (one position, also for a moving source).
- Moving sources: the position of a moving walker is that of each step; a moving vehicle has no distance-dependent amplitude and no change of speed; digging and climbing do not move.
- Not included: polarization fading, laser phase noise, soil propagation, a trained classifier, a GUI, Simulink.
- The elongation must stay within +-pi of phase (`out.MaxDL`); larger events wrap.
- Memory: simulation needs about 4.5 times the stored waterfall; `dasim.device` refuses a recording above `MemoryLimitGB`.
- Positions are accurate to a few metres: the correction is the delay of the pulse kernel (4.75 m for a 10 m rectangular pulse
  with 2 m spacing, about 1.85 x Resolution for a Gaussian pulse); the remaining mean error was within 0.25 x Resolution in our study.
- Detection of the default device was checked up to 20 km along the fibre with a 400 m window (information only; the margin
  between event and background scores shrinks with distance).
- Only one profile (`generic`) is provided; its values are assumptions, not those of a product.

## Tests

**Seeds.** One simulation uses the random streams Seed to Seed+4 (fibre; events; receiver noise; Seed+3 = dataset window values; Seed+4 = noisy channels), so runs with neighbouring seeds share streams. The static gate (180 runs) uses 12 seeds (1 to 12, neighbouring) and ONE event position (200 m); the moving gate uses 6 seeds. They are kept unchanged. The studies added later space their seeds by at least 10 (validation/LARGE_STUDY_RULES.md).

Two gates are reported separately: the static gate (180 runs, `tests/slow/runGate.m`) and the moving gate (162 runs: walking, running, vehicle, 3 devices, 3 speeds, 6 seeds, `tests/slow/runGateMoving.m`, result in `tests/slow/gate_moving_result.txt`): the detected position is within the device limit of the true path in 100 % of the runs, and within the limit of the mid-recording position in 96.9 % (the fast vehicle, 15 m/s, passes 60 m in 4 s: 13 of its 18 runs).

One command runs everything (several minutes):

```matlab
cd tests
runAllTests(IncludeSlow=true)    % fast tests (about 1 minute) + slow tests: position study, gate, calibration study, peak-frequency check, example
runAllTests                      % fast tests only
```

Both error if any test fails. From a shell: `matlab -batch "cd tests; runAllTests(IncludeSlow=true)"`.
`tests/reference/` holds the output of the original engine for one seed (made with `make_reference.m`).

## License

MIT, see [LICENSE](LICENSE).

## Large simulated study
`validation/LARGE_STUDY_RULES.md` and `LARGE_STUDY_RESULTS.md`: 2400 event runs (8 event types, 3 devices, random positions, 5 strengths, noisy channels off and on) and 2400 background runs, default detector against B+R. Clean fibre: all events found within the device limit from Coupling 0.3 (B+R) or 1 (default); with the assumed noisy channels the rate falls to 37-58 % even at Coupling 1.
