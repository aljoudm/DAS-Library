function R = noiseModelLoo(variant, tag, cacheDir, resultsDir)
%NOISEMODELLOO  Leave-one-recording-out check of the noise model on the Brno dev quiet windows (rules: NOISE_MODEL_RULES.md, addenda 2 and 3).
%   R = noiseModelLoo("base")   model and device at 500 Hz, 1.0209523 m
%   R = noiseModelLoo("slow")   real windows at 250 Hz (dasim's FFT low-pass, every 2nd sample); simulation with NoiseModel measured at 500 Hz + AdaptNoise
%   R = noiseModelLoo("slowfold") same real windows as "slow", simulation with AntiAlias=false (folded)
%   R = noiseModelLoo("coarse") real windows with every 2nd channel (2.0419 m); simulation with the model measured at 1.0209523 m + AdaptNoise
%   Locked recordings are never read. Real windows come from detectorStudyV2's cache (tempdir/detector_v2_cache).
arguments
    variant (1,1) string = "base"
    tag (1,1) string = "noise_model_v3_loo"
    cacheDir (1,1) string = fullfile(tempdir, 'detector_v2_cache')
    resultsDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results')
end
M = load(fullfile(cacheDir, 'M.mat')).M;
M = M(M.kind == "quiet" & M.role == "dev", :);
recs = sort(unique(M.recording));
fs0 = 500;  sp0 = 1.0209523;
% real windows at the measured rate and spacing, and in the variant
base = cell(1, height(M));  var = cell(1, height(M));
for i = 1:height(M)
    X = double(load(M.file(i)).X);
    base{i} = dasim.importRecording(X, SamplingRate=fs0, ChannelSpacing=sp0);
    switch variant
        case "base",   var{i} = base{i};
        case {"slow", "slowfold"},   var{i} = dasim.importRecording(dasim.internal.decimateFft(X, fs0, 2, 2), SamplingRate=fs0/2, ChannelSpacing=sp0);
        case "coarse", var{i} = dasim.importRecording(X(1:2:end, :), SamplingRate=fs0, ChannelSpacing=2*sp0);
    end
end
fsv = var{1}.fs;  spv = var{1}.z(2) - var{1}.z(1);
nCh = size(var{1}.dL, 1);
args = {};  anti = {};
switch variant
    case "slow", args = {'AdaptNoise', true, 'UnlockAdapt', true}; anti = {'AntiAlias', true};
    case "slowfold", args = {'AdaptNoise', true, 'UnlockAdapt', true};            % same real windows, simulation folds the energy above the new Nyquist back
    case "coarse", args = {'AdaptNoise', true, 'UnlockAdapt', true};
end
dev = dasim.device("generic", ChannelSpacing=spv, Resolution=max(2, spv*1.0001), PulseRate=fsv, FiberLength=nCh*spv + 0.3);
if dev.NumChannels ~= nCh, error('noiseModelLoo:channels', 'device has %d channels, variant windows have %d', dev.NumChannels, nCh); end
nPer = 6;  warning('off', 'dasim:simulate:noiseChannelSpacing');  warning('off', 'dasim:simulate:noiseModelRate');
simModel = {};  fr = zeros(numel(recs), 1);  nmF = cell(1, numel(recs));  seedN = 2000;
for k = 1:numel(recs)
    tr = ~(M.recording == recs(k));
    nm = dasim.noiseFromRecording(base(tr), Group=double(categorical(M.recording(tr))).', EdgePad=false);
    nmF{k} = nm.Fractions;  fr(k) = nm.NoisyFraction;
    for j = 1:nPer
        rec = dasim.simulate(dev, [], 'Duration', 8, 'Seed', seedN, 'NoiseModel', nm, args{:}, anti{:});
        simModel{end+1} = dasim.importRecording(double(dasim.process(rec).dL), SamplingRate=fsv, ChannelSpacing=spv); %#ok<AGROW>
        seedN = seedN + 10;
    end
    fprintf('fold %d/%d done\n', k, numel(recs));
end
simWhite = cell(1, 30);
for i = 1:30
    simWhite{i} = dasim.importRecording(double(dasim.process(dasim.simulate(dev, [], Duration=8, Seed=1000 + 10*(i-1))).dL), SamplingRate=fsv, ChannelSpacing=spv);
end
band = [8 0.4*fsv];  nF = 64;  edges = linspace(0, fsv/2, nF + 1);  fc = (edges(1:end-1) + edges(2:end)) / 2;
qs = [5 25 50 75 95 99 100];
sets = {var, simWhite, simModel};  names = ["real held-out" "simulated white" "simulated model"];
spread = zeros(3, numel(qs));  score = zeros(3, 3);  shp = zeros(3, nF);
for k = 1:3
    ratios = [];  P = [];  sc = [];
    for i = 1:numel(sets{k})
        o = sets{k}{i};
        [r, f, psd] = dasim.internal.noiseStats(o.dL, fsv, band);
        ratios = [ratios; r / median(r)]; %#ok<AGROW>
        pb = zeros(size(psd, 1), nF);
        for b = 1:nF, pb(:, b) = mean(psd(:, f >= edges(b) & f < edges(b+1) + (b == nF)), 2); end
        sh = median(pb, 1);  P = [P; sh / mean(sh(fc <= band(2)))]; %#ok<AGROW>
        sc(end+1) = dasim.detect(o, Band=band).score; %#ok<AGROW>
    end
    spread(k, :) = prc(ratios, qs);  shp(k, :) = mean(P, 1);  score(k, :) = [median(sc) prc(sc, 90) max(sc)];
end
inb = fc <= band(2);
dB = @(a, b) 10*log10(max(a, 1e-12) ./ max(b, 1e-12));
R.variant = variant;  R.fractionPerFold = fr;  R.foldFractions = nmF;
R.spread = array2table(spread, 'RowNames', cellstr(names), 'VariableNames', "q" + qs);
R.ratio = array2table([spread(2, :) ./ spread(1, :); spread(3, :) ./ spread(1, :)], 'RowNames', {'white/real', 'model/real'}, 'VariableNames', "q" + qs);
R.score = array2table(score, 'RowNames', cellstr(names), 'VariableNames', {'median', 'p90', 'max'});
R.specDb = array2table([sqrt(mean(dB(shp(1, inb), shp(2, inb)).^2)); sqrt(mean(dB(shp(1, inb), shp(3, inb)).^2))], 'RowNames', {'real vs white', 'real vs model'}, 'VariableNames', {'rmsDb'});
if ~isfolder(resultsDir), mkdir(resultsDir); end
writetable(R.spread, fullfile(resultsDir, tag + "_spread.csv"), 'WriteRowNames', true);
writetable(R.score, fullfile(resultsDir, tag + "_scores.csv"), 'WriteRowNames', true);
writetable(table(fc(:), shp(1, :).', shp(2, :).', shp(3, :).', 'VariableNames', {'freq_Hz', 'real_held_out', 'sim_white', 'sim_model'}), fullfile(resultsDir, tag + "_spectrum.csv"));
disp(R.spread); disp(R.ratio); disp(R.specDb); disp(R.score);
fprintf('noisy fraction per fold (mean of model recordings): min %.4f median %.4f max %.4f\n', min(fr), median(fr), max(fr));
end

function q = prc(x, p)
x = sort(x(:));  n = numel(x);  q = zeros(size(p));
for i = 1:numel(p), q(i) = x(max(1, min(n, ceil(p(i)/100 * n)))); end
end
