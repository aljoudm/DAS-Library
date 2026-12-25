%% Make a labelled data set for machine learning
% One question: how do I get many labelled windows of simulated DAS data, with the event type and position of every window? The windows are written to one
% HDF5 file in your temporary folder, read back, and one window of each class is plotted.

%% Write the data set
dev  = dasim.device("generic", FiberLength=120, PulseRate=2000);
file = fullfile(tempdir, "dasim_labelled.h5");
info = dasim.makeDataset(dev, file, WindowsPerClass=4, Duration=1, Seed=1, Margin=30);
disp(info)

%% Read it back
D = dasim.readDataset(file);
fprintf("%d windows, %d samples at %g Hz, %d channels\n", size(D.dL, 1), size(D.dL, 2), D.fs, size(D.dL, 3));
disp(D.labels(1:6, :))

%% Look at one window
imagesc(squeeze(D.dL(1, :, :))); xlabel("channel"); ylabel("sample"); title("window 1: " + string(D.labels.class(1)))
