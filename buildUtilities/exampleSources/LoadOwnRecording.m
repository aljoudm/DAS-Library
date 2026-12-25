%% Load your own recording
% One question: how do I use a recording that an interrogator made? The toolbox does not control an interrogator: it reads a matrix (or an HDF5 file) of
% channels by time and needs two numbers from you: the sampling rate and the channel spacing. Here a matrix made with random numbers stands in for your data.

%% Put the matrix into the toolbox
X = 1e-9 * randn(200, 4000);                                   % [channels x time]; replace with your own data
out = dasim.importRecording(X, SamplingRate=500, ChannelSpacing=1.0);
% For a file:  out = dasim.importRecording("file.h5", Dataset="/path/in/file", SamplingRate=..., ChannelSpacing=..., Channels=[1 400], Samples=[1 20000]);

%% Check that the part you call quiet is quiet
% Before you build a threshold or a baseline from quiet recordings, let checkQuiet look for loud channels, activity that repeats elsewhere on the cable and edge effects.
res = dasim.checkQuiet(out);
disp(res.Problems)

%% Detect
hit = dasim.detect(out);
fprintf("strongest place at %.1f m, score %.2f\n", hit.position, hit.score);
