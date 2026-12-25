%% First event: where is the person walking?
% One question: given a recording of one person walking on a fibre, at which position along the fibre does the detector put the event?
% Run the sections one after the other. Nothing needs a toolbox other than base MATLAB.

%% Simulate the fibre, the event and the recording
% A 1 km fibre, one walking person at 400 m, 2 s of data. The seed makes the result repeatable.
dev = dasim.device("generic", FiberLength=1000, PulseRate=2000);
ev  = dasim.event("walking", Position=400);
rec = dasim.simulate(dev, ev, Duration=2, Seed=1);
out = dasim.process(rec);

%% Detect
% dasim.detect returns the position of the strongest event and a score. The score has no unit; it is the energy at the strongest place divided by the typical energy of the fibre.
hit = dasim.detect(out);
fprintf("true position %.0f m, detected %.1f m, score %.1f\n", ev.Position, hit.position, hit.score);

%% Look at it
% The waterfall shows time (vertical) against position (horizontal). The marker is the detected position.
dasim.plotWaterfall(out, hit, Truth=rec.truth);
