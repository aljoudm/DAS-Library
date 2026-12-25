function T = noiseModelDiagnose(cacheDir)
%NOISEMODELDIAGNOSE  Which part of the noise model (spectrum colouring or noisy channels) raises the detector score of simulated quiet windows? (diagnosis only, no new version)
arguments
    cacheDir (1,1) string = fullfile(tempdir, 'detector_v2_cache')
end
M = load(fullfile(cacheDir, 'M.mat')).M;  M = M(M.kind == "quiet" & M.role == "dev", :);
W = arrayfun(@(i) dasim.importRecording(double(load(M.file(i)).X), SamplingRate=500, ChannelSpacing=1.0209523), 1:height(M), 'UniformOutput', false);
nm = dasim.noiseFromRecording(W, Group=double(categorical(M.recording)).', EdgePad=false);
dev = dasim.device("generic", ChannelSpacing=1.0209523, Resolution=2, PulseRate=500, FiberLength=300*1.0209523 + 0.3);
nmC = nm;  nmC.Fractions(:) = 0;                 % colour only
nmN = nm;  nmN.Shape(:) = 1;                     % noisy channels only
cases = {"white", []; "colour only", nmC; "noisy channels only", nmN; "both", nm};
rows = {};
for c = 1:size(cases, 1)
    sc = zeros(1, 30);
    for i = 1:30
        if isempty(cases{c, 2}), rec = dasim.simulate(dev, [], Duration=8, Seed=3000 + 10*i);
        else, rec = dasim.simulate(dev, [], Duration=8, Seed=3000 + 10*i, NoiseModel=cases{c, 2}); end
        sc(i) = dasim.detect(dasim.process(rec)).score;
    end
    rows(end+1, :) = {cases{c, 1}, median(sc), prctile90(sc), max(sc)}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'noise', 'median', 'p90', 'max'});  T.noise = string(T.noise);
disp(T);  writetable(T, fullfile(fileparts(mfilename('fullpath')), 'results', 'noise_model_v3_diagnosis.csv'));
end
function q = prctile90(x), x = sort(x(:)); q = x(ceil(0.9 * numel(x))); end
