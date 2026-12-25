function crossExtract2(root, job, nJobs, opts)
%CROSSEXTRACT2  Pieces and windows read with 2 s of padding on both sides (EDGE fix, CROSS_BASELINE_RULES2.md). Resumable, run several processes.
%   Files in tempdir/cross_baseline2: piece_<q>_<p>.mat (Xp: channels x 6000 single, 500 Hz, central 4000 samples = the 8 s piece; E: channels x 3 band energies 8-200, 2-200, 8-60 Hz
%   from the band-pass of the padded record, central part only) and win_<n>.mat (the 131 old windows, Xp: 300 x 6000).
arguments
    root (1,1) string
    job (1,1) double = 1
    nJobs (1,1) double = 1
    opts.Dir (1,1) string = fullfile(tempdir, 'cross_baseline2')
end
if ~isfolder(opts.Dir), mkdir(opts.Dir); end
C = crossSetup(root);  R = C.rec;  M = C.M;  W = C.W;
bands = [8 200; 2 200; 8 60];  g = 0;  pad = 40000;
for q = 1:height(R)
    for p = 1:R.nP(q)
        g = g + 1;  if mod(g - 1, nJobs) + 1 ~= job, continue, end
        f = fullfile(opts.Dir, sprintf('piece_%02d_%02d.mat', q, p));
        if isfile(f), continue, end
        hi = h5info(R.h5(q), '/Acquisition/Raw[0]/RawData').Dataspace.Size(2);
        s0 = (p - 1) * R.wr(q) * R.spr(q) + 1;
        Xp = crossSlab(R.h5(q), 1:R.nch(q), s0 - pad, 160000 + 2 * pad, hi, 40);
        E = bandEnergies(Xp, bands);
        save(f, 'Xp', 'E', '-v7.3');
        fprintf('crossExtract2 job %d: piece %d/%d of recording %d\n', job, p, R.nP(q), q);
    end
end
for i = 1:height(M)
    g = g + 1;  if mod(g - 1, nJobs) + 1 ~= job, continue, end
    f = fullfile(opts.Dir, sprintf('win_%03d.mat', i));
    if isfile(f), continue, end
    q = find(R.name == M.recording(i));
    hi = h5info(R.h5(q), '/Acquisition/Raw[0]/RawData').Dataspace.Size(2);
    s0 = W.r0(i) * R.spr(q) + 1;
    Xp = crossSlab(R.h5(q), W.c0(i):(W.c0(i) + 299), s0 - pad, 160000 + 2 * pad, hi, 40);
    save(f, 'Xp', '-v7.3');
    fprintf('crossExtract2 job %d: window %d/%d\n', job, i, height(M));
end
end

function E = bandEnergies(Xp, bands)
E = zeros(size(Xp, 1), size(bands, 1));
for b = 1:size(bands, 1)
    for i0 = 1:500:size(Xp, 1)
        ii = i0:min(i0 + 499, size(Xp, 1));
        Xf = dasim.internal.bandpass(double(Xp(ii, :)), 500, bands(b, :), 2);
        E(ii, b) = mean(Xf(:, 1001:5000).^2, 2);
    end
end
end
