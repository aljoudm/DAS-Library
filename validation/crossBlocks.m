function crossBlocks(root)
%CROSSBLOCKS  Block energies of every channel of every piece, from the padded pieces of crossExtract2: band-pass of the padded record (2 s real data each side, mirror at the start/end of a recording),
%   central 8 s cut into 16 blocks of 0.5 s, mean square per block. File tempdir/cross_baseline2/blk_<q>_<p>.mat with B [channels x 16 x 3] single, bands 8-200, 2-200, 8-60 Hz.
C = crossSetup(root);  R = C.rec;  bands = [8 200; 2 200; 8 60];
for q = 1:height(R)
    for p = 1:R.nP(q)
        f = fullfile(tempdir, 'cross_baseline2', sprintf('blk_%02d_%02d.mat', q, p));
        if isfile(f), continue, end
        Xp = load(fullfile(tempdir, 'cross_baseline2', sprintf('piece_%02d_%02d.mat', q, p)), 'Xp').Xp;
        B = zeros(size(Xp, 1), 16, 3, 'single');
        for b = 1:3
            for i0 = 1:500:size(Xp, 1)
                ii = i0:min(i0 + 499, size(Xp, 1));
                Xf = dasim.internal.bandpass(double(Xp(ii, :)), 500, bands(b, :), 2);
                B(ii, :, b) = single(squeeze(mean(reshape(Xf(:, 1001:5000).^2, numel(ii), 250, 16), 2)));
            end
        end
        save(f, 'B');
    end
    fprintf('crossBlocks: recording %d/%d\n', q, height(R));
end
end
