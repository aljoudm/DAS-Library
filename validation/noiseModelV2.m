function R = noiseModelV2(root)
%NOISEMODELV2  Noise model estimated again without edge effects (mirror-padded band-pass) and without windows that have hidden activity (hiddenActivity test); compared with the old model. The Monte Carlo study is NOT rerun.
%   Four models from the dev quiet windows of the old set (61): A old (all windows, no padding), B padding only, C without hidden-activity windows only, D both (the proposed version 2).
%   Compared: level, fractions of noisy channels, noisy ratio, spectrum shape (rms dB difference to A in 0-200 Hz), spread of the per-channel rms (quantiles of rms / median), and the detector score of the windows.
arguments, root (1,1) string, end
C = crossSetup(root);  M = C.M;  H = load(fullfile(tempdir, 'cross_baseline2', 'hidden_masks.mat'));  R0 = C.rec;  W = C.W;
Cm = M;  hid = false(height(M), 1);
for i = 1:height(M)
    if Cm.kind(i) ~= "quiet" || Cm.role(i) ~= "dev", continue, end
    q = find(R0.name == Cm.recording(i));  ch = W.c0(i):(W.c0(i) + 299);  a = W.r0(i);  b = a + R0.wr(q) - 1;  wr = R0.wr(q);
    mk = H.hidMask{q};  act = false(300, 1);
    for pp = unique(max(1, min(size(mk, 2), floor(a / wr) + 1)):max(1, min(size(mk, 2), floor(b / wr) + 1)))
        ov = min(b, pp * wr - 1) - max(a, (pp - 1) * wr) + 1;  if ov >= 0.25 * wr, act = act | mk(ch, pp); end
    end
    hid(i) = mean(act) > 0.05;
end
sel = find(Cm.kind == "quiet" & Cm.role == "dev");
fprintf('dev quiet windows: %d, with hidden activity: %d, without: %d\n', numel(sel), sum(hid(sel)), sum(~hid(sel)));
sp = 1.0209523;  fs = 500;
load1 = @(i) dasim.importRecording(double(load(Cm.file(i)).X), SamplingRate=fs, ChannelSpacing=sp);
O = arrayfun(load1, sel, 'UniformOutput', false);  keep = ~hid(sel);
names = ["A old" "B padded" "C no hidden" "D padded + no hidden"];
nm = {dasim.noiseFromRecording(O, EdgePad=false), dasim.noiseFromRecording(O, EdgePad=true), dasim.noiseFromRecording(O(keep), EdgePad=false), dasim.noiseFromRecording(O(keep), EdgePad=true)};
% direct measurements per set, windows A (all) and D (kept)
qs = [5 25 50 75 95 99];  rows = {};
for k = 1:4
    pad = k == 2 || k == 4;  use = 1:numel(O);  if k >= 3, use = find(keep); end
    ratios = [];  sc = [];
    for i = use(:).'
        r = dasim.internal.noiseStats(O{i}.dL, fs, [8 200], pad);  ratios = [ratios; r / median(r)]; %#ok<AGROW>
        sc(end+1) = dasim.detect(O{i}, EdgePad=pad).score; %#ok<AGROW>
    end
    q = quantile(ratios, qs / 100);
    rows(end+1, :) = [{names(k), numel(use), nm{k}.Level, nm{k}.NoisyFraction, nm{k}.NoisyRatio}, num2cell(q(:).'), {median(sc)}]; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', [{'model','windows','level','noisyFraction','noisyRatio'}, "q" + qs, {'medianScore'}]);  T.model = string(T.model);
disp(T);
inb = nm{1}.Freq <= 200;  dB = @(a, b) 10 * log10(max(a, 1e-12) ./ max(b, 1e-12));
for k = 2:4, fprintf('spectrum shape %s vs A: rms difference %.2f dB (0-200 Hz); lowest bin ratio %.2f, highest %.2f\n', names(k), sqrt(mean(dB(nm{k}.Shape(inb), nm{1}.Shape(inb)).^2)), nm{k}.Shape(1) / nm{1}.Shape(1), nm{k}.Shape(find(inb, 1, 'last')) / nm{1}.Shape(find(inb, 1, 'last'))); end
for k = 1:4, fprintf('%s: fractions per window-group median %.3f (iqr %.3f-%.3f), n groups %d\n', names(k), median(nm{k}.Fractions), quantile(nm{k}.Fractions, 0.25), quantile(nm{k}.Fractions, 0.75), numel(nm{k}.Fractions)); end
R = struct('T', T, 'nm', {nm}, 'hid', hid, 'sel', sel);
writetable(T, fullfile(fileparts(mfilename('fullpath')), 'results', 'noise_model_v2_compare.csv'));
end
