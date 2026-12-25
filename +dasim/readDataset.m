function D = readDataset(file)
%DASIM.READDATASET  Read a file written by dasim.makeDataset.
%   D = dasim.readDataset("out/set1.h5")
%   D.dL [window x time x channel] single, metres     D.t [1 x time] s     D.z [1 x channel] m
%   D.labels  table read from the CSV of the same name     D.fs  sample rate [Hz]
arguments
    file (1,1) string
end
if ~isfile(file)
    error('dasim:readDataset:noFile', 'File %s not found. Check the path, or make the file first with dasim.makeDataset(dev, file).', file);
end
[folder, name, ~] = fileparts(file);
csvFile = fullfile(folder, name + ".csv");
raw = h5read(file, '/dL');                   % channel x time x window
D.dL = permute(raw, [3 2 1]);
D.t  = h5read(file, '/t');
D.z  = h5read(file, '/z');
D.fs = h5readatt(file, '/', 'sample_rate_Hz');
if isfile(csvFile)
    D.labels = readtable(csvFile, 'TextType', 'string');
else
    D.labels = table();
end
end
