function r = speedRange(type)
%SPEEDRANGE  Range [lo hi] of the source speed [m/s] drawn per window by dasim.makeDataset (Moving=true); [] = the type stays in place.
%   walking  [1.14 1.85]  [MEASURED: Brno labels, dev recordings, 6 events]   min-max of the speed of the labelled curves (1.27-1.68 m/s), widened by 10 %
%   running  [0.94 4.94]  [MEASURED: Brno labels, 5 events of one recording]  (1.04-4.49 m/s), widened by 10 %; weak evidence, the labelled curves of
%                                                                              that class include slow stretches
%   vehicle  [1.16 15.2]  [MEASURED: Brno labels, dev recordings, 16 events]   (1.29-13.8 m/s), widened by 10 %
%   Speed = (channels crossed x channel spacing) / (rows x time per row) from a straight-line fit of each label curve. The held-out recordings
%   were not used. Animal, digging, climbing and background do not move in the dataset ([ASSUMED]: no data).
switch lower(string(type))
    case "walking", r = [1.14 1.85];
    case "running", r = [0.94 4.94];
    case "vehicle", r = [1.16 15.2];
    otherwise,      r = [];
end
end
