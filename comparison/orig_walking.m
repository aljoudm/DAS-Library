addpath(fullfile(origRoot, 'src'));  setup_paths();
cfg = struct('L_win_m', 300, 'T_win_s', 2, 'fs_win_hz', 510, 'PRF_hz', 2000);
W = das_window('walking', 0, 1, 1, cfg);
fprintf('position %.2f m, score %.1f\n', W.z_hat, W.S);
