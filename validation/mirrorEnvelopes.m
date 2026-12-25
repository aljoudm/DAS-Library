function E = mirrorEnvelopes(root)
%MIRROREXPERIMENT helper: log band energy (8-200 Hz) per channel in 0.1 s bins for every recording (all pieces of crossExtract), cached.
f = fullfile(tempdir, 'cross_baseline', 'envelopes.mat');
if isfile(f), E = load(f).E; return, end
C = crossSetup(root);  R = C.rec;  nR = height(R);
E = cell(nR, 1);
for q = 1:nR
    env = zeros(R.nch(q), R.nP(q) * 80, 'single');
    for p = 1:R.nP(q)
        X = load(fullfile(tempdir, 'cross_baseline', sprintf('piece_%02d_%02d.mat', q, p)), 'X').X;
        P = zeros(size(X, 1), 80, 'single');
        for i0 = 1:500:size(X, 1)
            ii = i0:min(i0 + 499, size(X, 1));
            Xf = dasim.internal.bandpass(double(X(ii, :)), 500, [8 200], 2);
            P(ii, :) = single(squeeze(mean(reshape(Xf.^2, numel(ii), 50, 80), 2)));
        end
        env(:, (p-1)*80 + (1:80)) = log10(P + 1);
    end
    E{q} = env;
end
save(f, 'E', '-v7.3');
end
