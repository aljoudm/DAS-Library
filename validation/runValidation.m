function runValidation(root, cacheDir)
%RUNVALIDATION  Walking, vehicle and running: real Brno events versus simulated events (tables and figures).
%   runValidation("path/to/das_brno")            root holds extract/ (labels) and raw/ (h5 files); outputs go to validation/results and validation/figures
%   runValidation(root, cacheDir)                cache folder for the features (default: a folder in tempdir)
%   The recordings are never copied or committed; only feature tables and figures are written. About 10 minutes.
%   Simulated devices: A = generic (10 m resolution, 2 m spacing, 20 m gauge); B = 2 m resolution, 1 m spacing, 10 m gauge (assumed), peak power
%   2.5 W so that its SNR equals that of A (34.8 dB). 40 windows per class and device, natural variation on.
arguments
    root (1,1) string
    cacheDir (1,1) string = fullfile(tempdir, 'valcache')
end
here = fileparts(mfilename('fullpath'));
addpath(fileparts(here));  addpath(here);
if ~isfolder(cacheDir), mkdir(cacheDir); end
outFig = fullfile(here, 'figures');  outRes = fullfile(here, 'results');
if ~isfolder(outFig), mkdir(outFig); end
if ~isfolder(outRes), mkdir(outRes); end
devA = dasim.device("generic", FiberLength=150, PulseRate=2000);
devB = dasim.device("generic", FiberLength=150, PulseRate=2000, Resolution=2, ChannelSpacing=1, GaugeLength=10, PeakPower=2.5);
dur = struct('walking', 8, 'running', 8, 'vehicle', 6);
for c = ["walking" "running" "vehicle"]
    realFeatureTable(root, c, cacheDir);
    for d = ["A" "B"]
        f = fullfile(cacheDir, "sim_" + c + "_" + d + ".mat");
        if ~isfile(f)
            dev = devA;  if d == "B", dev = devB; end
            [R, ex] = simEventFeatures(c, dev, 40, Duration=dur.(c), Seed=100, WantBursts=c ~= "vehicle"); %#ok<ASGLU>
            save(f, 'R', 'ex');
        end
    end
    [C, P] = compareClass(c, cacheDir);
    disp(c); disp(C); disp(P);
    writetable(C, fullfile(outRes, c + "_features.csv"));
    if ~isempty(P), writetable(P, fullfile(outRes, c + "_parameters.csv")); end
    classFigure(c, root, cacheDir, fullfile(outFig, c + ".png"));
end
writetable(describeFence(root), fullfile(outRes, 'fence_description.csv'));
end
