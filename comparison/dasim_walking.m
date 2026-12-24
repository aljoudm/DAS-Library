addpath(dasimRoot);
dev = dasim.device("generic", FiberLength=300, PulseRate=2000);
rec = dasim.simulate(dev, dasim.event("walking", Position=150), Duration=2, Seed=1);
hit = dasim.detect(dasim.process(rec));
fprintf('position %.2f m, score %.1f\n', hit.position, hit.score);
