% ex02_dataset  Labelled windows of simulated DAS data: write, read back, look at one window per class.
%   Run it as is (data go to tempdir), or set  outFolder = "some/folder"  and  windowsPerClass = N  first.
%   The small sample in data/sample was made with:
%     outFolder = "data/sample"; windowsPerClass = 3; windowLength = 120; windowDuration = 1; run examples/ex02_dataset.m
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root);
if ~exist('outFolder', 'var'),        outFolder = fullfile(tempdir, 'dasim_ex02'); end
if ~exist('windowsPerClass', 'var'),  windowsPerClass = 10; end
if ~exist('windowLength', 'var'),     windowLength = 300; end
if ~exist('windowDuration', 'var'),   windowDuration = 2; end
if ~exist('windowMargin', 'var'),     windowMargin = min(40, windowLength/4); end

dev  = dasim.device("generic", FiberLength=windowLength, PulseRate=2000);
file = fullfile(outFolder, 'sample.h5');
info = dasim.makeDataset(dev, file, WindowsPerClass=windowsPerClass, Duration=windowDuration, Seed=1, Margin=windowMargin);
D = dasim.readDataset(file);
fprintf('%d windows, %d samples at %g Hz, %d channels\n', size(D.dL, 1), size(D.dL, 2), D.fs, size(D.dL, 3));
disp(D.labels(1:8, :));
