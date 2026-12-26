function [nm, info] = noiseModelD(root)
%NOISEMODELD  Noise model version D: dev quiet windows WITHOUT hidden activity (hiddenActivity test, >5 % channels active), estimated with EdgePad=true, grouped by recording.
%   Weighting: each RECORDING is one group and counts once (its noisy fraction and ratio, its normalised spectrum shape and its level are measured inside the recording and then the median
%   over recordings is taken); a recording with more windows does not count more. Windows of a recording with hidden activity are dropped; a recording with no window left drops out.
%   Same 61 dev quiet windows as the old model A (crossSetup, role dev, kind quiet), nothing from the locked recordings.
arguments, root (1,1) string = string(getenv("DASIM_BRNO_DIR")), end
C = crossSetup(root);  M = C.M;  H = load(fullfile(tempdir, 'cross_baseline2', 'hidden_masks.mat'));  R0 = C.rec;  W = C.W;
hid = false(height(M), 1);
for i = 1:height(M)
    if M.kind(i) ~= "quiet" || M.role(i) ~= "dev", continue, end
    q = find(R0.name == M.recording(i));  ch = W.c0(i):(W.c0(i) + 299);  a = W.r0(i);  b = a + R0.wr(q) - 1;  wr = R0.wr(q);
    mk = H.hidMask{q};  act = false(300, 1);
    for pp = unique(max(1, min(size(mk, 2), floor(a / wr) + 1)):max(1, min(size(mk, 2), floor(b / wr) + 1)))
        ov = min(b, pp * wr - 1) - max(a, (pp - 1) * wr) + 1;  if ov >= 0.25 * wr, act = act | mk(ch, pp); end
    end
    hid(i) = mean(act) > 0.05;
end
sel = find(M.kind == "quiet" & M.role == "dev" & ~hid);
O = arrayfun(@(i) dasim.importRecording(double(load(M.file(i)).X), SamplingRate=500, ChannelSpacing=1.0209523), sel, 'UniformOutput', false);
[rn, ~, g] = unique(M.recording(sel));
nm = dasim.noiseFromRecording(O, Group=g(:).', EdgePad=true);
info = struct('M', M, 'hid', hid, 'sel', sel, 'windows', numel(sel), 'recordings', numel(rn), 'perRecording', accumarray(g, 1).', 'names', rn.');
fprintf('model D: %d windows in %d recordings (%s)\n', info.windows, info.recordings, mat2str(info.perRecording));
save(fullfile(tempdir, 'noise_model_D.mat'), 'nm', 'info');
end
