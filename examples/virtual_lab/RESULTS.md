# Virtual laboratory: results
Run after `RULES.md` was written. One script and one 300 dpi figure per question (`figures/`). Output numbers below are those printed by the scripts. Library version: the commit that contains this file; no library file was changed for it.
Changes made AFTER the first run (listed so that nothing is hidden): lab 1 uses 10 fibres and a 1 m channel spacing (one fibre scatters the profile by speckle; at 2 m spacing a 5 m gauge is rounded to 6 m) and a second, refined theory line was added
after the cause of a disagreement was found; lab 5's rule for "seen" was changed twice because the first versions measured localisation and flanks of a peak, not resolution (the final rule is in the script; events at Coupling 5 so that noise spikes do not decide; a 137 Hz variant tests the in-phase idea).
The first theory lines were not changed; the refined one is drawn in addition.

## 1. Gauge length (`lab1_gauge.m`, `figures/lab1_gauge.png`)
Theory as written: peak = dL min(G,W)/W, width = max(G,W). Simulation (10 fibres, Noise off, R = 10 m, G = 5-40 m, W = 2-40 m): **disagrees for narrow events and short gauges**: peak / ideal = 0.38-0.40 (G = 5 m, W = 2-5 m), 0.78-0.80 (G = 10 m, W = 2-5 m), 0.68 (G = 10 m, W = 10 m), 0.81-1.07 for the rest.
Cause found: the pulse averages the phase over R in the optical field (`simulate.m`, `filter(p, ...)`) and `process.m` averages once more over one pulse length: two averages of R = 10 m. A refined theory (W, G and two R rectangles, drawn dotted) agrees: peak / refined = 0.92-1.07; FWHM within -2.1 to +1.7 m (sampling 1 m).
**Answer:** the peak is dL min(G,W)/W only when G and W are both larger than about R; below that the pulse smears it (to 40 % at G = 5 m). The apparent width is about max(G, W), widened by the pulse: 13-14 m for G = 5-10 m instead of 5-10 m.
Not modelled: strain that varies along the section (the stretch is uniform), polarisation, a gauge defined by a filter with a sinc response.

## 2. Pulse width (`lab2_pulse_width.m`, `figures/lab2_pulse_width.png`)
| R [m] | SNR theory [dB] (anchored at R = 2) | SNR simulated | FWHM max(G=20,R) | FWHM simulated | detection (walking, Coupling 1, 20 runs) |
|---|---|---|---|---|---|
| 2 | 20.5 | 20.5 | 20 | 20 | 0/20 [0.00-0.16] |
| 4 | 26.6 | 27.0 | 20 | 20 | 0/20 [0.00-0.16] |
| 8 | 32.6 | 33.6 | 20 | 20 | 20/20 [0.84-1.00] |
| 16 | 38.6 | 39.5 | 20 | 26 | 20/20 [0.84-1.00] |
| 32 | 44.6 | 44.5 | 32 | 50 | 16/20 [0.58-0.92] |
SNR: the R^2 law (6 dB per doubling) holds within 1.0 dB. Width: agrees up to R = 8 m, then the simulated width is larger (26 against 20, 50 against 32): the same two pulse averages as in lab 1 (not repeated here).
Detection: **the lesson of ex03 is confirmed and quantified**: at R = 2 and 4 m (SNR 20-27 dB) 0 of 20 walking events at Coupling 1 were found at a 2 % false-alarm target; from R = 8 m (33 dB) all were. At R = 32 m the rate falls to 0.80, probably because the response is 50 m wide and the position must be within 10 m (not tested).
**Answer:** SNR grows as R^2 (6 dB per doubling), the width grows as max(gauge, R) plus a pulse smear; a weak event needs about 30 dB or more to be found by the default detector, so a short pulse buys resolution at the price of detectability.
Not modelled: nonlinear effects of high pulse power, a detector whose score depends on R (the same detector is used for all R).

## 3. Pulse rate (`lab3_pulse_rate.m`, `figures/lab3_pulse_rate.png`)
Longest fibre c/(2 n f): theory and `dasim.device` (bisection) agree to the printed precision (408.4, 204.2, 102.1, 51.05, 25.52 km for 250...4000 Hz); this is the same formula as in the device code, so it checks the implementation, not the physics.
Aliasing: the apparent frequency of a sine of 0.2-1.4 times the Nyquist frequency equals |f - k f_pulse| exactly for 12 of 14 cases (0.0 Hz difference at 1 Hz resolution). The two exceptions are f = f_pulse/2 exactly: the simulated sine sampled at the pulse times is sin(pi n) = 0, the signal vanishes (apparent frequency 0, not 250 or 500 Hz). That is the Nyquist theorem's own edge case, not a disagreement.
**Answer:** the longest fibre is c/(2 n f_pulse) (100 km at 1 kHz) and the highest frequency is f_pulse/2; above it the line appears at |f - k f_pulse|, and exactly at f_pulse/2 it may vanish.
Not modelled: any filter before the sampling (a real interrogator can average pulses), laser coherence limits, pulse-rate dependent fading.

## 4. Reach (`lab4_reach.m`, `figures/lab4_reach.png`)
SNR at the fibre start 34.8 dB. Hard limit d0 = SNR(0)/(2 a) = 87 km (0.2 dB/km) and 17.4 km (1.0 dB/km).
Detection rate (walking, Coupling 3, 20 runs, false-alarm target 2 % at each distance): 0.95 up to 30 km (6 km), **0.50 at 45 km (0.40 at 9 km), 0.00 from 60 km (12 km)**. Theory (the same event at d = 0 with the noise raised by 2 a d dB) and simulation give **identical** numbers in every point (same seeds):
`StartDistance` is a power factor exactly equivalent to more noise, as expected; this confirms the implementation, it is not an independent test of the physics.
The detector fails long before the hard limit: it loses half the events at SNR about 17 dB (not 0 dB) and all at about 11 dB.
**Answer:** reach for this event and detector is about (SNR(0) - 17 dB)/(2 a) = 45 km at 0.2 dB/km and 9 km at 1.0 dB/km; the 0 dB limit (87 and 17 km) is never reached.
Not modelled: Raman, Brillouin or nonlinear loss, dispersion, amplifiers, polarisation fading, a window longer than 400 m (the rate depends on the SNR only).

## 5. Two events at once (`lab5_two_events.m`, `figures/lab5_two_events.png`)
Rule (final): two peaks of the 5-channel smoothed energy profile that each stand out by at least half of the highest peak (prominence), each within one gauge length of its event. Both seen in at least 80 % of 20 runs (Coupling 5, Noise on):
| G | theory max(G, R), R = 10 m | simulation, both 100 Hz | simulation, 100 Hz and 137 Hz |
|---|---|---|---|
| 10 m | 10 m | 25 m (0.85) | 25 m |
| 20 m | 20 m | 40 m (1.00; 0.60-0.70 at 25-30 m) | 40 m |
| 40 m | 40 m | 50 m (0.95; 0.05 at 40 m) | 50 m |
**Disagreement:** the smallest separation is 2.5, 2 and 1.25 times the theory. The in-phase hypothesis (amplitudes of two equal sines add between the events and fill the valley) was tested with a 137 Hz second event: no difference, so it is not the cause.
Probable cause (checked on numbers from lab 1, not by an extra run): the refined response width of one event (W = 5 m) is 13, 20 and 40 m for G = 10, 20, 40 m, and the detector's own 5-channel smoothing (10 m) is added to the width of every peak: 23, 30, 50 m, against 25, 40, 50 m found. G = 10 m also never reaches 100 % at large separations (0.85 at 80 m): the position tolerance (one gauge, 10 m) is tight for the scatter of the peak position.
**Answer:** with the default detector two equal events are both seen from about 2.5 gauge lengths (G = 10 m), 2 (20 m) and 1.25 (40 m); closer than about the gauge length plus 10 m they merge into one peak.
Not modelled / not tested: events of different strength (a weak event next to a strong one is harder), moving events, other Smooth settings of `dasim.detect`.

## 5b. Extra run for lab 5: smoothing over 1 channel instead of 5 (`Sm = 1; lab5_two_events`, `figures/lab5_two_events_smooth1.png`)
Prediction written before the run (`RULES.md`, last addendum): every smallest separation falls by 5-15 m (about 10 m), to about 15 / 30 / 40 m, if the 5-channel smoothing (10 m) of the energy profile is the cause of the excess over the theory.
Result (same seeds, same rule, both 100 Hz): smallest separation **20 / 30 / 50 m** for G = 10 / 20 / 40 m (with 5-channel smoothing: 25 / 40 / 50 m); with 137 Hz: 20 / 25 / 50 m (25 / 40 / 50 m).
Fall: 5 m, 10 m and **0 m**. G = 10 m (at the lower limit) and G = 20 m moved as predicted; **G = 40 m did not move: the prediction fails for it. The smoothing is therefore not the (only) cause.**
What remains is an excess over the theory max(G, R) of 10 m for every gauge (20 against 10, 30 against 20, 50 against 40): a constant of the size of the pulse resolution R = 10 m. That fits the double pulse averaging found in lab 1 (R is in the response twice), but this was NOT tested here; it is a pattern, not a proven cause. The 137 Hz variant gives the same within one step of the grid (5 m), as before.
