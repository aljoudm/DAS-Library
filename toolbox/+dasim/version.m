function v = version()
%DASIM.VERSION  Version of the DAS Simulation Toolbox (semantic versioning), as a string.
%
%   v = dasim.version()
%
%   Every saved result of the toolbox (recordings from dasim.simulate, threshold from dasim.calibrateThreshold, result of dasim.evaluate, HDF5 files of dasim.makeDataset) stores this version, all options and the seed, so that
%   the result can be repeated from this information alone (dasim.reproduce).
%
%   Example
%     disp(dasim.version())
%
%   See also dasim.about, dasim.reproduce.
v = "0.1.0";
end
