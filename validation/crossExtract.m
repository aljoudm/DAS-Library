function crossExtract(root, job, nJobs, opts)
%CROSSEXTRACT  Cut every Brno recording into 8 s pieces (all channels) and store band energies per channel (rules: CROSS_BASELINE_RULES.md, section 0).
%   crossExtract(root, job, nJobs)   job = 1..nJobs takes every nJobs-th piece (run several MATLAB processes); resumable.
%   Files in tempdir/cross_baseline/piece_<recording index>_<piece>.mat: X (channels x 4000, single, 500 Hz), E (channels x 3: bands 8-200, 2-200, 8-60 Hz).
arguments
    root (1,1) string
    job (1,1) double = 1
    nJobs (1,1) double = 1
    opts.Dir (1,1) string = fullfile(tempdir, 'cross_baseline')
end
if ~isfolder(opts.Dir), mkdir(opts.Dir); end
A = brnoEvents(root, AllFolders=true);
recs = unique(A.recording, 'stable');
bands = [8 200; 2 200; 8 60];
g = 0;
for q = 1:numel(recs)
    R = A(A.recording == recs(q), :);
    spr = R.spr(1);  nrow = floor(R.nt(1) / spr);  wr = ceil(8 * 20000 / spr);  nP = floor(nrow / wr);
    for p = 1:nP
        g = g + 1;
        if mod(g - 1, nJobs) + 1 ~= job, continue, end
        f = fullfile(opts.Dir, sprintf('piece_%02d_%02d.mat', q, p));
        if isfile(f), continue, end
        r0 = (p - 1) * wr;
        X = brnoSlab(R.h5(1), 1:R.nch(1), r0, r0 + wr - 1, spr, R.nt(1), 40);
        X = X(:, 1:4000);
        E = zeros(size(X, 1), 3);
        for b = 1:3
            for i0 = 1:500:size(X, 1)
                ii = i0:min(i0 + 499, size(X, 1));
                Xf = dasim.internal.bandpass(double(X(ii, :)), 500, bands(b, :), 2);
                E(ii, b) = mean(Xf.^2, 2);
            end
        end
        save(f, 'X', 'E', '-v7.3');
        fprintf('crossExtract job %d: %s piece %d/%d done\n', job, recs(q), p, nP);
    end
end
end
