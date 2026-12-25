function R = noiseModelLooD(resultsDir)
%NOISEMODELLOOD  Leave-one-recording-out check of the noise model, version A (all 61 dev quiet windows, EdgePad=false, as noiseModelLoo "base") against version D (windows without hidden activity, EdgePad=true), Addendum 2 of MONTE_CARLO_RULES.md.
%   For each of the 13 recordings: model from the other 12 (A: all their windows; D: their windows without hidden activity), 6 simulated windows of 8 s per fold (the same seeds for A and D), compared with the REAL held-out windows:
%   all of them and only those without hidden activity. Score = dasim.detect default (EdgePad as the version: false for A, true for D) and the spread of the per-channel rms (noiseStats).
arguments, resultsDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'results'), end
[~, info] = noiseModelD();  M = info.M;  hid = info.hid;  sel = find(M.kind == "quiet" & M.role == "dev");
fs = 500;  sp = 1.0209523;
O = arrayfun(@(i) dasim.importRecording(double(load(M.file(i)).X), SamplingRate=fs, ChannelSpacing=sp), sel, 'UniformOutput', false);
rec = M.recording(sel);  hs = hid(sel);  recs = unique(rec);
dev = dasim.device("generic", ChannelSpacing=sp, Resolution=2, PulseRate=fs, FiberLength=300*sp + 0.3);
band = [8 0.4*fs];  rows = {};
for ver = ["A" "D"]
    pad = ver == "D";  simS = [];  seedN = 2000;  realAll = [];  realNH = [];  fr = [];
    for k = 1:numel(recs)
        tr = rec ~= recs(k);  if ver == "D", tr = tr & ~hs; end
        [~, ~, g] = unique(rec(tr));
        nm = dasim.noiseFromRecording(O(tr), Group=g(:).', EdgePad=pad);  fr(end+1) = nm.NoisyFraction; %#ok<AGROW>
        for j = 1:6
            r = dasim.simulate(dev, [], 'Duration', 8, 'Seed', seedN, 'NoiseModel', nm);  o = dasim.importRecording(double(dasim.process(r).dL), SamplingRate=fs, ChannelSpacing=sp);
            simS(end+1) = dasim.detect(o, Band=band, EdgePad=pad).score;  seedN = seedN + 10; %#ok<AGROW>
        end
        for i = find(rec == recs(k)).'
            s = dasim.detect(O{i}, Band=band, EdgePad=pad).score;  realAll(end+1) = s; %#ok<AGROW>
            if ~hs(i), realNH(end+1) = s; end %#ok<AGROW>
        end
    end
    rows(end+1, :) = {char(ver), numel(simS), median(simS), prc(simS, 90), max(simS), numel(realAll), median(realAll), prc(realAll, 90), numel(realNH), median(realNH), prc(realNH, 90), median(fr)}; %#ok<AGROW>
end
R = cell2table(rows, 'VariableNames', {'model','simWindows','simMedian','simP90','simMax','realAll','realAllMedian','realAllP90','realNoHidden','realNoHiddenMedian','realNoHiddenP90','noisyFractionMedianFold'});
writetable(R, fullfile(resultsDir, 'noise_model_D_loo_scores.csv'));  disp(R);
end
function q = prc(x, p)
x = sort(x(:));  n = numel(x);  q = x(max(1, min(n, ceil(p/100 * n))));
end
