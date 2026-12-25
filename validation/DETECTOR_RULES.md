# Rules for the detector study on real recordings (written BEFORE running; nothing is tuned)

Question: does `dasim.detect`, exactly as it is, find the annotated events of the public Brno DAS dataset
(Tomasov et al. 2025, doi 10.1038/s41597-025-05088-4, CC BY), and how often does it raise a false alarm on quiet parts?
A bad result is reported as it is and is not fixed in this step. No parameter of `dasim.detect` (Band [8 200] Hz, EdgeChannels 8, Smooth 5) is changed.

## Data
- All 16 downloaded recordings. Event windows: the 11 recordings of the classes walking, running, vehicle (car), fence, construction.
  Quiet windows: all 16 (the folders longboard, manipulation, openclose and regular are only used to know where labelled curves are).
- Signal: raw int16 counts (unknown units), int16 wraps undone, mean removed, FFT low-pass and decimation 20 kHz -> 500 Hz (as in the waveform validation).
  `out = struct(dL = counts, z = (channel-1)*spacing, fs = 500)`. The score is scale-free (ratio to the median), so the units do not matter.
- Window: 8 s x 300 channels (about 306 m, 1.02 m per channel).

## Event windows (one per annotated curve = one event)
- Time: 8 s centred on the middle row of the curve (clipped to the recording). Channels: 300 centred on the channel of the curve at that time (clipped).
- Labelled path of the window: every labelled curve of the recording that has rows inside the window (position per row, in metres).
- **Correct detection**: score > threshold AND the distance from `hit.position` to the nearest point of a labelled path of the window is <= 10 m
  (10 m = the nominal resolution scale of the instrument, 20 ns pulse ~ 2 m, plus hand-drawn labels and an unknown position offset of the gauge centre).
- **Wrong position**: score > threshold but the distance is > 10 m. **Miss**: score <= threshold.
- Position error = distance to the nearest labelled path point (detected windows only); also reported: distance to the position of the event's own curve at the
  middle of the window.

## Quiet windows and the threshold
- Quiet window: 8 s x 300 channels, 5 per recording, time centres at 10, 30, 50, 70, 90 % of the recording; the channel window is the first of the fixed centres
  150, 450, 750, 1050, 1350 (clipped to the fibre) whose range plus 100 channels at each side does not touch the channel range (xmin..xmax) of any labelled curve whose rows
  fall within the time window +- 1 s. If none is free the window is skipped. Quiet windows may still contain unlabelled activity (not checked).
- Threshold for recording R: the k-th smallest score of the quiet windows of all OTHER recordings, k = ceil((n+1)(1-0.05)) (the rule of `dasim.calibrateThreshold`, target
  false-alarm rate 5 % per 8-s window). So the threshold never sees the recording it is applied to. A fixed target of 5 % is the only choice made.
- False alarm: a quiet window of R with score above its threshold.

## Report
Per class: number of event windows, correct, wrong position, missed (fractions with 95 % Wilson intervals), position error (median, quartiles). False-alarm rate
with its interval. Also: scores of event and quiet windows, and which recordings were used before.

## Recordings used before (roles)
`dev` recordings were used to fit parameters of the simulator (walking ring frequency: walking2; moving vehicle ranges and speed ranges: the dev recordings);
`locked` recordings (walking_2023-04-17T121933, fence_2023-04-17T123117, auto4_2023-06-06T144655) were looked at in the waveform study after the fit. The detector has never
been run on any of them, and nothing of this study feeds back into the simulator. The simulator parameters do not enter the detector.

## Limits
Another interrogator and site; unknown gauge length and units; hand-drawn labels; quiet windows are only "not labelled"; 10 m tolerance is a choice made before looking;
few events per class (confidence intervals are wide); fence events are 0.3-0.5 s long and sit in an 8-s window.
