function movingSims(cacheDir, classes, devNames, tag, opts)
%MOVINGSIMS  Simulated features of MOVING events (40 windows per class and device) into cacheDir/sim_<class>_<dev><tag>.mat.
%   movingSims(cache, ["vehicle" "walking"], ["A" "B" "B4"], "_mov", Ranges=struct(...), Width=4)
arguments
    cacheDir (1,1) string
    classes (1,:) string
    devNames (1,:) string
    tag (1,1) string = "_mov"
    opts.Ranges = struct()
    opts.Width = []
    opts.N (1,1) double = 40
end
D = studyDevices();
dur = struct('walking', 8, 'running', 8, 'vehicle', 6);
for c = classes
    for d = devNames
        [R, ex] = simEventFeatures(c, D.(d), opts.N, Duration=dur.(c), Seed=100, WantBursts=c ~= "vehicle", Moving=true, Ranges=opts.Ranges, Width=opts.Width); %#ok<ASGLU>
        save(fullfile(cacheDir, "sim_" + c + "_" + d + tag + ".mat"), 'R', 'ex');
        fprintf('%s %s done\n', c, d);
    end
end
end
