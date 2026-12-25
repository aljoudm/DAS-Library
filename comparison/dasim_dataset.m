addpath(dasimRoot);
dev = dasim.device("generic", FiberLength=300, PulseRate=2000);
dasim.makeDataset(dev, fullfile(outDir, 'set.h5'), WindowsPerClass=3, Seed=1, Duration=2, ...
    Classes=["walking" "running" "digging" "climbing" "vehicle" "animal"], Moving=false);
