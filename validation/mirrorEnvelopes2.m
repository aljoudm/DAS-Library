function E = mirrorEnvelopes2(root)
%MIRRORENVELOPES2  Like mirrorEnvelopes but from the padded pieces (crossExtract2): log band energy 8-200 Hz in 0.1 s bins, band-pass applied to the padded record, central part only.
f = fullfile(tempdir, 'cross_baseline2', 'envelopes2.mat');
if isfile(f), E = load(f).E; return, end
C = crossSetup(root);  R = C.rec;  E = cell(height(R), 1);
for q = 1:height(R)
    env = zeros(R.nch(q), R.nP(q) * 80, 'single');
    for p = 1:R.nP(q)
        Xp = load(fullfile(tempdir, 'cross_baseline2', sprintf('piece_%02d_%02d.mat', q, p)), 'Xp').Xp;
        P = zeros(size(Xp, 1), 80, 'single');
        for i0 = 1:500:size(Xp, 1)
            ii = i0:min(i0 + 499, size(Xp, 1));
            Xf = dasim.internal.bandpass(double(Xp(ii, :)), 500, [8 200], 2);
            P(ii, :) = single(squeeze(mean(reshape(Xf(:, 1001:5000).^2, numel(ii), 50, 80), 2)));
        end
        env(:, (p-1)*80 + (1:80)) = log10(P + 1);
    end
    E{q} = env;
end
save(f, 'E', '-v7.3');
end
