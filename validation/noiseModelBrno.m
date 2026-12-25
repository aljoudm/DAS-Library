function R = noiseModelBrno(cacheDir, resultsDir, split, tag)
%NOISEMODELBRNO  (versions 1 and 2 of the study; with the current library the model is version 3, so rerunning gives other numbers - see noiseModelLoo.m)  Noise model from Brno dev quiet windows against held-out quiet windows (rules: NOISE_MODEL_RULES.md).
%   R = noiseModelBrno(cacheDir, resultsDir, split, tag)   split 1: odd recordings estimate, even held out; split 2: swapped. tag = prefix of the csv files.
%   cacheDir = folder of detectorStudyV2 (M.mat and the windows)
arguments
    cacheDir (1,1) string = fullfile(tempdir, 'detector_v2_cache')
    resultsDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
    split (1,1) double = 1
    tag (1,1) string = "noise_model"
end
M = load(fullfile(cacheDir, 'M.mat')).M;
M = M(M.kind == "quiet" & M.role == "dev", :);              % locked windows are never read
recs = sort(unique(M.recording));
est = recs(1:2:end);  held = recs(2:2:end);
if split == 2, [est, held] = deal(held, est); end
sp = 1.0209523;  fs = 500;
load1 = @(f) dasim.importRecording(double(load(f).X), SamplingRate=fs, ChannelSpacing=sp);
oEst = arrayfun(@(i) load1(M.file(i)), find(ismember(M.recording, est)), 'UniformOutput', false);
oHeld = arrayfun(@(i) load1(M.file(i)), find(ismember(M.recording, held)), 'UniformOutput', false);
nm = dasim.noiseFromRecording(oEst, EdgePad=false);
fprintf('noiseModelBrno: %d estimate windows (%d recordings), %d held-out windows (%d recordings)\n', numel(oEst), numel(est), numel(oHeld), numel(held));

dev = dasim.device("generic", ChannelSpacing=sp, Resolution=2, PulseRate=fs, FiberLength=300*sp + 0.3);
if dev.NumChannels ~= 300, error('noiseModelBrno:channels', 'device has %d channels, expected 300', dev.NumChannels); end
nS = 30;  seeds = 1000 + 10*(0:nS-1);
sW = cell(1, nS);  sM = cell(1, nS);
for i = 1:nS
    sW{i} = toOut(dasim.process(dasim.simulate(dev, [], Duration=8, Seed=seeds(i))), fs, sp);
    sM{i} = toOut(dasim.process(dasim.simulate(dev, [], Duration=8, Seed=seeds(i), NoiseModel=nm)), fs, sp);
    fprintf('  simulated %d/%d\n', i, nS);
end
S = struct('real', {oHeld}, 'simWhite', {sW}, 'simModel', {sM});
names = ["real held-out" "simulated white" "simulated model"];  sets = {oHeld, sW, sM};

% 1. spread of level
qs = [5 25 50 75 95 99 100];  band = nm.Band;
spread = zeros(3, numel(qs));  score = zeros(3, 3);  shp = zeros(3, 64);
edges = linspace(0, fs/2, 65);
for k = 1:3
    ratios = [];  P = [];  sc = [];
    for i = 1:numel(sets{k})
        o = sets{k}{i};
        [r, f, psd] = dasim.internal.noiseStats(o.dL, fs, band);
        ratios = [ratios; r / median(r)]; %#ok<AGROW>
        pb = zeros(size(psd, 1), 64);
        for b = 1:64, pb(:, b) = mean(psd(:, f >= edges(b) & f < edges(b+1) + (b == 64)), 2); end
        sh = median(pb, 1);  inb = nm.Freq <= 200;  P = [P; sh / mean(sh(inb))]; %#ok<AGROW>
        sc(end+1) = dasim.detect(o).score; %#ok<AGROW>
    end
    spread(k, :) = prc(ratios, qs);
    shp(k, :) = mean(P, 1);
    score(k, :) = [median(sc) prc(sc, 90) max(sc)];
end
inb = nm.Freq <= 200;
dB = @(a, b) 10*log10(max(a, 1e-12) ./ max(b, 1e-12));
specDiff = [sqrt(mean(dB(shp(1, inb), shp(2, inb)).^2)); sqrt(mean(dB(shp(1, inb), shp(3, inb)).^2))];
R.spread = array2table(spread, 'RowNames', cellstr(names), 'VariableNames', "q" + qs);
R.score = array2table(score, 'RowNames', cellstr(names), 'VariableNames', {'median', 'p90', 'max'});
R.shapeRmsDiffDb = array2table(specDiff, 'RowNames', {'real vs white', 'real vs model'}, 'VariableNames', {'rmsDb'});
R.nm = nm;  R.shape = shp;  R.freq = nm.Freq;
R.ratioSimOverReal = array2table([spread(2, :) ./ spread(1, :); spread(3, :) ./ spread(1, :)], 'RowNames', {'white/real', 'model/real'}, 'VariableNames', "q" + qs);
if ~isfolder(resultsDir), mkdir(resultsDir); end
writetable(R.spread, fullfile(resultsDir, tag + "_spread.csv"), 'WriteRowNames', true);
writetable(R.score, fullfile(resultsDir, tag + "_scores.csv"), 'WriteRowNames', true);
T = table(nm.Freq(:), shp(1, :).', shp(2, :).', shp(3, :).', 'VariableNames', {'freq_Hz', 'real_held_out', 'sim_white', 'sim_model'});
writetable(T, fullfile(resultsDir, tag + "_spectrum.csv"));
disp(R.spread); disp(R.ratioSimOverReal); disp(R.shapeRmsDiffDb); disp(R.score);
fprintf('model: level %.4g (units %s), noisy fraction %.3f, ratios max %.2f, %d estimate windows\n', nm.Level, nm.Units, nm.NoisyFraction, nm.Ratios(end), numel(oEst));
end

function o = toOut(p, fs, sp)
o = dasim.importRecording(double(p.dL), SamplingRate=fs, ChannelSpacing=sp);
end

function q = prc(x, p)
x = sort(x(:));  n = numel(x);  q = zeros(size(p));
for i = 1:numel(p), q(i) = x(max(1, min(n, ceil(p(i)/100 * n)))); end
end
