addpath(fullfile(origRoot, 'src'));  setup_paths();
cfg = struct('L_win_m', 300, 'T_win_s', 2, 'fs_win_hz', 510, 'PRF_hz', 2000);
types = {'walking', 'running', 'digging', 'climbing', 'vehicle', 'animal'};  n = 18;
s = RandStream('mt19937ar', 'Seed', 1);  coup = exp(0.4 * randn(s, n, 1) - 0.08);
id = strings(n, 1);  cls = strings(n, 1);  pos = zeros(n, 1);  snr = zeros(n, 1);  sd = zeros(n, 1);
for w = 1:n
    t = types{mod(w-1, numel(types)) + 1};
    W = das_window(t, 0, coup(w), 10*(w-1) + 1, cfg);
    if w == 1, dL = zeros(n, size(W.dL, 1), size(W.dL, 2), 'single'); end
    dL(w, :, :) = W.dL;
    id(w) = sprintf('w%05d', w);  cls(w) = t;  pos(w) = W.z0;  snr(w) = W.snr_db;  sd(w) = 10*(w-1) + 1;
end
labels = table(id, cls, pos, snr, coup, sd);
save(fullfile(outDir, 'orig_set.mat'), 'dL', 'labels', '-v7.3');  writetable(labels, fullfile(outDir, 'orig_set.csv'));
