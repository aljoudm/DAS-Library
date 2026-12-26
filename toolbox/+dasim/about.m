function varargout = about()
%DASIM.ABOUT  Version, the functions of the toolbox with one line each, and where to start.
%
%   dasim.about()            prints the overview
%   info = dasim.about()     returns it as a struct (Version, Functions, Start) and prints nothing
%
%   The toolbox simulates a phase-sensitive OTDR (DAS) recording of intrusion events and reads real recordings; it does not control or replace an
%   interrogator. Base MATLAB only.
%
%   Example
%     info = dasim.about();  disp(info.Functions)
%
%   See also dasim.device, dasim.detect, dasim.evaluate.
F = [ ...
 "device"             "a simulated instrument (pulse rate, gauge length, resolution, fibre length ...)"
 "fiber"              "the random Rayleigh scatterers of a fibre (made by simulate for you)"
 "event"              "one event to put on the fibre: walking, running, digging, climbing, vehicle, sine ..., static or moving"
 "simulate"           "the recording (optical field) of a fibre with events; noise, noisy channels, noise model, distance"
 "process"            "optical field -> stretch of the fibre dL(position, time)"
 "detect"             "the strongest event: position and score (options for real recordings: blocks, baseline)"
 "calibrateThreshold" "a detection threshold for a chosen false-alarm rate, from simulated or real quiet recordings"
 "channelBaseline"    "the quiet level of every channel, recorded before use, for detect(Baseline=...)"
 "comparePath"        "distance of a detection to the true path of an event (also for moving events)"
 "plotWaterfall"      "time against distance picture with the detection and the truth"
 "makeDataset"        "many labelled simulated windows for training or testing a classifier"
 "readDataset"        "reads such a dataset back"
 "importRecording"    "a real recording (matrix or HDF5) in the same form as a simulated one; units and gauge are never guessed"
 "noiseFromRecording" "the noise of a real quiet recording as a model that simulate can use"
 "evaluate"           "how well a detector (yours or a built-in one) finds labelled events: detection rate, position error, chance level"
 "checkQuiet"         "warns when recordings called quiet are not quiet (loud channels, repeated activity, edge effect)"
 "version"            "the version of the toolbox (stored in every saved result)"
 "reproduce"          "repeats a simulated recording from the information stored in it"
 "about"              "this overview"];
info.Version = dasim.version();

info.Functions = F;
info.Start = ["doc/GettingStarted.mlx: the shortest first run (about 10 seconds)", ...
              "examples/*.mlx: FirstEvent, PulseAndGauge, HowFar, LabelledDataSet, LoadOwnRecording, TestOwnDetector (Live Scripts)", ...
              "examples/virtual_lab: five questions about a DAS system, answered by short scripts", ...
              "README.md, and help dasim.simulate (every function has a help text)"];
if nargout > 0, varargout{1} = info;  return, end
fprintf('dasim, version %s\n\nFunctions (type help dasim.<name> for details):\n', info.Version);
for i = 1:size(F, 1), fprintf('  dasim.%-20s %s\n', F(i, 1), F(i, 2)); end
fprintf('\nWhere to start:\n');
for i = 1:numel(info.Start), fprintf('  %s\n', info.Start(i)); end
end
