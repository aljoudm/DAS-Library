function [sc, pos] = lineScore(out, base, opts)
%LINESCORE  Line-following score (CROSS_BASELINE_RULES.md, part 4) of a processed recording (dasim.process output), optionally with a channel baseline.
arguments
    out struct
    base = []
    opts.Band (1,2) double = [8 200]
end
nb = round(0.5 * out.fs);  nK = floor(size(out.dL, 2) / nb);  nCh = size(out.dL, 1);
Eb = zeros(nCh, nK);
for i0 = 1:500:nCh
    ii = i0:min(i0 + 499, nCh);
    Xf = dasim.internal.bandpass(double(out.dL(ii, 1:nb*nK)), out.fs, opts.Band, 2);
    Eb(ii, :) = squeeze(mean(reshape(Xf.^2, numel(ii), nb, nK), 2));
end
E0f = ones(1, nCh);
if ~isempty(base), E0f = max(base.E0(:).', base.Floor * median(base.E0)); end
[sc, pos] = lineScoreEb(Eb, E0f, out.z(:).');
end
