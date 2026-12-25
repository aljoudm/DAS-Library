%% Choose a pulse length and a gauge length
% One question: how do the gauge length and the pulse length change what a short event looks like? The same walking event is simulated with several choices
% and the detection score and the position error are printed. The numbers belong to this simulated fibre and noise; they are a way to compare choices, not a rule.

%% Compare the choices
gauges = [5 10 20];            % gauge length in m
pulses = [5 10];               % pulse length expressed as spatial resolution in m
res = [];
for g = gauges
    for p = pulses
        dev = dasim.device("generic", FiberLength=300, PulseRate=2000, GaugeLength=g, Resolution=p, ChannelSpacing=2);
        ev  = dasim.event("walking", Position=150);
        rec = dasim.simulate(dev, ev, Duration=2, Seed=3);
        hit = dasim.detect(dasim.process(rec));
        res = [res; g p hit.score abs(hit.position - ev.Position)]; %#ok<AGROW>
    end
end
T = array2table(res, VariableNames=["GaugeLength_m" "Pulse_m" "Score" "PositionError_m"]);
disp(T)

%% Read the table
% Compare the rows. Here the longer pulse gives the higher score, because more of the event's energy falls into one resolution cell; the gauge length changes how far a
% short event is smeared over the channels. Change Seed to see how much of a difference is only noise before you choose.
