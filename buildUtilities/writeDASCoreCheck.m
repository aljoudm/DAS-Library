function writeDASCoreCheck(dirOut)
%WRITEDASCORECHECK  Write a simulated recording with dasim.exportDASCore and a reference.json (shape, 20 samples, time and distance axis) for tests/python/check_dascore.py.
arguments, dirOut (1,1) string = fullfile("build", "dascore"), end
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
if ~isfolder(dirOut), mkdir(dirOut); end
out = dasim.process(dasim.simulate(dasim.device("generic", FiberLength=100, PulseRate=1000), dasim.event("walking", Position=50), Duration=1, Seed=1));
f = fullfile(dirOut, "test.h5");  dasim.exportDASCore(out, f, Overwrite=true);
X = double(out.dL);  [nc, nt] = size(X);  rs = RandStream('mt19937ar', 'Seed', 1);
it = randi(rs, nt, 20, 1);  ic = randi(rs, nc, 20, 1);
s = cell(20, 1);  for k = 1:20, s{k} = [it(k) - 1, ic(k) - 1, X(ic(k), it(k))]; end
ref = struct('n_time', nt, 'n_distance', nc, 'samples', {s}, 'time_s', double(out.t(:)).', 'distance_m', double(out.z(:)).');
fid = fopen(fullfile(dirOut, "reference.json"), 'w');  fwrite(fid, jsonencode(ref, PrettyPrint=false));  fclose(fid);
fprintf('wrote %s and reference.json\n', f);
end
