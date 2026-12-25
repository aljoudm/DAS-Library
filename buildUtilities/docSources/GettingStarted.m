%% Getting started with the DAS Simulation Toolbox
% The toolbox simulates the recording of a distributed acoustic sensing (phase-sensitive OTDR) interrogator when something happens near a fibre, finds the event in a
% recording, and tests detectors on simulated and on measured recordings. It does not control or replace an interrogator: it simulates one, and it reads recordings that
% an interrogator has made. Everything is in the namespace dasim, and it needs base MATLAB only.

%% 1. A first event
% Positions are always metres along the fibre.
dev = dasim.device("generic", FiberLength=1000, PulseRate=2000);      % the interrogator and the fibre
ev  = dasim.event("walking", Position=400);                          % what happens, and where
rec = dasim.simulate(dev, ev, Duration=2, Seed=1);                   % the raw recording; the seed makes it repeatable
out = dasim.process(rec);                                            % elongation per channel and time
hit = dasim.detect(out);                                             % the strongest place and a score
fprintf("detected at %.1f m (true 400 m), score %.1f\n", hit.position, hit.score);

%% 2. Look at it
dasim.plotWaterfall(out, hit, Truth=rec.truth);

%% 3. Your own recording
% A matrix of channels by time, plus the sampling rate and the channel spacing, is all the toolbox needs. Then every function above works on it.
% Before you build a threshold or a baseline from recordings that you call quiet, check them.
X = 1e-9 * randn(200, 4000);                                         % replace with your own data
mine = dasim.importRecording(X, SamplingRate=500, ChannelSpacing=1);
disp(dasim.checkQuiet(mine).Problems)

%% 4. Test a detector
% dasim.evaluate takes a detector (a function handle or the name of a built-in one), recordings and labels, and returns the detection rate at a fixed false-alarm
% rate, the position error and the chance level, with intervals. The example TestOwnDetector shows it step by step.

%% 5. What to read next
% The examples (FirstEvent, PulseAndGauge, HowFar, LabelledDataSet, LoadOwnRecording, TestOwnDetector) each answer one question. help dasim.detect and the other help
% texts list every option with its unit and its limits. Validation results and what they do not show are in the folder validation of the repository.
