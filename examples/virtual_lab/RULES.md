# Virtual laboratory: expectations written BEFORE the scripts were run

Five questions, one script each (`lab1_gauge.m` ... `lab5_two_events.m`), public functions of `dasim` only. For every question: the theoretical expectation and where it comes from,
what is measured in the simulation, how theory and simulation are compared, and what the simulator does not model. If they disagree, the disagreement is reported with its cause;
the theory is not adjusted afterwards (a refined theory that includes the cause may be drawn as a second line and is labelled as such).
**Sources.** No external publication is quoted: the expectations are derived from the relations built into the library (formulas in `dasim.device`, `dasim.process`, `dasim.fiber`,
cited by file) and from textbook relations (Nyquist theorem, Beer-Lambert law, convolution of rectangles), which are standard and are derived here, not looked up. Nothing is claimed about a real interrogator.
Common settings: device `generic`, short fibre, Noise as stated; random seeds spaced by 10; confidence intervals are 95 % Wilson intervals for rates.

## 1. Gauge length (`lab1_gauge.m`)
Question: how do the gauge length G and the event width W set the signal amplitude and the apparent width of an event?
Expectation. `dasim.process` measures, at position z, the elongation between z and z+G (file `process.m`, step 2). An event of total elongation dL spread uniformly over width W
(the ramp of `simulate.m`) therefore gives a peak amplitude dL * min(G, W)/W, and a response along z that is the convolution of two rectangles (W and G): a trapezoid with plateau |W-G|,
base W+G and full width at half maximum max(W, G). The pulse resolution R (a rectangle of length R, `process.m` step 3) adds a third rectangle: the ideal expectation (without it) predicts
too large a peak for narrow events. Measured: Noise off, a sine event (100 Hz, 30 nm) of width W in {2, 5, 10, 20, 40} m for G in {5, 10, 20, 40} m; peak = the largest rms of dL along z divided by the rms of the true waveform;
width = FWHM of the amplitude profile. Comparison: ratio to the ideal expectation and to the expectation with R. Not modelled: strain that varies along W, directional (polarisation) effects, gauge as a filter with a sinc response.

## 2. Pulse width (`lab2_pulse_width.m`)
Question: how do the pulse width (resolution R) and the signal-to-noise ratio trade against each other, and what does that do to detection?
Expectation. Resolution R = c*tau/(2n) (`device.m`). The mean backscattered power at the start is proportional to R (`P_bs0 = PeakPower*S*alpha*R`), the receiver noise is proportional to the receiver bandwidth 1/tau, so
SNR is proportional to R^2: +6.02 dB per doubling of R. Measured: SNR of the simulated field (noise-free field power over noise power, first 30 channels) for R in {2, 4, 8, 16, 32} m; the width of the response of a 1 m event (FWHM, Noise off);
and the detection rate of the default detector for a walking event at Coupling = 1 with a threshold from 49 background runs per resolution (false-alarm target 2 %), 20 runs per point. The lesson of `examples/ex03_same_code_two_sources.m`:
at R = 2 m the default detector often failed at Coupling = 1; the expectation is that the rate rises with R, following the SNR. Not modelled: nonlinear effects of high pulse power, the dependence of the
detector's score on the spatial width of the energy (it is the same detector for all R).

## 3. Pulse rate (`lab3_pulse_rate.m`)
Question: what is the longest fibre and the highest vibration frequency for a given pulse rate?
Expectation. A pulse must return before the next is sent: L_max = c/(2 n f_pulse) (`device.m`: the error at PulseRate >= c/(2nL)). The slow-time signal is sampled at the pulse rate, so
the highest frequency that can be measured is f_pulse/2 (Nyquist theorem); a sine of frequency f above it appears at |f - k f_pulse| (alias). Measured: for f_pulse in {250, 500, 1000, 2000, 4000} Hz the longest fibre
for which `dasim.device` still works (bisection on FiberLength) against the formula; and sine events at f = 0.2 ... 1.4 x f_pulse/2 (Noise off): the frequency of the largest peak in the spectrum of dL at the event position,
against the alias formula. Not modelled: pulse-rate dependent fading, laser coherence limits to the frequency response, the sub-Nyquist smoothing of a real digitiser.

## 4. Reach (`lab4_reach.m`)
Question: how far along a fibre can an event be detected, for two attenuations?
Expectation. The backscattered power falls with the round-trip loss exp(-2 alpha z) (Beer-Lambert; `fiber.m`, StartDistance), the receiver noise does not: SNR(d) = SNR(0) - 2 a_dB d in dB, with a_dB the attenuation in dB/km.
Detection depends on distance only through that SNR, so the detection rate at distance d should equal the rate at d = 0 with the noise power raised by 2 a_dB d dB (a device with `SNR=` set to SNR(0) - 2 a_dB d). The distance where the SNR reaches 0 dB, d0 = SNR(0)/(2 a_dB), is
a hard upper limit of reach. Measured: a walking event (Coupling 3, 400 m window), a_dB in {0.2, 1.0} dB/km, 8 distances up to about 1.2 d0, 20 runs each (threshold: 49 background runs at the same distance and device, false-alarm target 2 %);
the "theory" curve is the d = 0 simulation with the lowered SNR. Not modelled: nonlinear loss, Raman/Brillouin effects, dispersion, an amplifier along the fibre, polarisation fading.

## 5. Two events at once (`lab5_two_events.m`)
Question: what is the smallest separation at which both of two events are seen?
Rule for "seen": the band energy per channel of `dasim.detect` (hit.E, smoothed over 5 channels) has two peaks if the two largest local maxima are at least 3 channels apart and the lowest value between them is below half of the smaller maximum
(valley rule). Both seen = two peaks AND each peak within 5 m of one of the true positions.
Expectation. Each event produces a response of full width at half maximum about max(G, W, R) (see 1); two equal responses separate when their separation is of the order of that width. Prediction: s_min of the order of G for the
generic settings (W = 5 m, R = 10 m: so about max(G, R) = 20 m at G = 20 m, and the response of the energy, being the square, is narrower than that of the amplitude). Measured: two sine events of equal strength (Coupling 1) separated by 5 ... 60 m,
G in {10, 20, 40} m, 20 runs per point (Noise on), the smallest separation at which both are seen in at least 80 % of runs. Theory line: s = max(G, R). Not modelled: events with different strengths (a weak event next to a strong one is harder), moving events.

## Addendum (written BEFORE the extra run of lab 5, after the first results)
Lab 5 found the smallest separation 25 / 40 / 50 m for G = 10 / 20 / 40 m against the theory 10 / 20 / 40 m. Probable cause (from lab 1, not yet tested): the smoothing of the energy profile over 5 channels (10 m at 2 m spacing) is added to the width of every peak; a rectangle of 10 m convolved with a response widens it by about 10 m.
Test: the same lab with the smoothing over 1 channel (no smoothing), same seeds, same rule (prominence 0.5 of the highest peak, each peak within one gauge length of its event).
Prediction: every smallest separation falls by about 10 m (accepted: a fall between 5 and 15 m for each G), to about 15, 30 and 40 m. If a value falls by less than 5 m or by more than 15 m the smoothing is NOT the (only) cause, and the report says so.
