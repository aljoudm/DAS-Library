%% How far along the fibre can I detect an event?
% One question: with this device, at which distance does the same event stop being detected? The same walking event is placed at several distances from the
% start of a long fibre. Light is lost along the fibre (the attenuation of the device), so the signal-to-noise ratio falls with distance.

%% Simulate the same event at several distances
dev = dasim.device("generic", FiberLength=4000, PulseRate=1000, ChannelSpacing=4);
pos = [500 1500 2500 3500];
score = zeros(size(pos));  err = zeros(size(pos));
for k = 1:numel(pos)
    ev  = dasim.event("walking", Position=pos(k), Coupling=0.3);     % a weak coupling makes the loss with distance visible
    rec = dasim.simulate(dev, ev, Duration=2, Seed=10*k);
    hit = dasim.detect(dasim.process(rec));
    score(k) = hit.score;  err(k) = abs(hit.position - pos(k));
end
disp(table(pos(:), score(:), err(:), VariableNames=["Distance_m" "Score" "PositionError_m"]))

%% Plot
plot(pos, score, "o-"); xlabel("distance along the fibre [m]"); ylabel("detection score"); grid on

%% Read the result
% A large position error (hundreds of metres or more) means that the detector picked a place that is not the event: the event was not detected at that distance.
% With the weak coupling used here only the nearest distances are found. Change Coupling, PulseRate or the seed and run again; one event per distance is one random draw,
% so repeat with other seeds before you trust a distance. dasim.calibrateThreshold gives the score threshold of a quiet recording for a chosen false-alarm rate.
