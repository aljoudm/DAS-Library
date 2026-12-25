function [sc, pos, nLines] = lineScoreEb(Eb, E0f, z, opts)
%LINESCOREEB  Line-following score of CROSS_BASELINE_RULES.md (part 4) from block energies.
%   [sc, pos, nLines] = lineScoreEb(Eb, E0f, z)    Eb [channels x blocks] band energy of 0.5 s blocks, E0f floored baseline per channel (ones if none),
%   z channel positions [m]. Block energies / baseline, smoothed over 5 channels (movmean), mean along straight lines of constant speed
%   (0, 0.5 ... 20 m/s, both directions) through every channel of the range at mid-recording, at least 4 s inside the range.
%   Score = highest line value / median of all line values; pos = mean position of the highest line over its inside blocks.
arguments
    Eb double
    E0f double
    z double
    opts.BlockSeconds (1,1) double = 0.5
    opts.EdgeChannels (1,1) double = 8
    opts.Smooth (1,1) double = 5
    opts.MinSeconds (1,1) double = 4
    opts.Speeds (1,:) double = [0 0.5 1 1.5 2 3 4 6 8 10 12 15 20]
end
[nCh, nB] = size(Eb);
dz = median(diff(z(:)));
ok = (opts.EdgeChannels + 1):(nCh - opts.EdgeChannels);
Es = movmean(Eb ./ E0f(:), opts.Smooth, 1);
tb = ((1:nB) - 0.5) * opts.BlockSeconds;  mid = nB * opts.BlockSeconds / 2;
minB = ceil(opts.MinSeconds / opts.BlockSeconds);
sp = opts.Speeds;  V = [0, sp(sp > 0), -sp(sp > 0)];
vals = [];  poss = [];
P = ok(:);
for v = V
    CH = P + round(v * (tb - mid) / dz);
    IN = CH >= ok(1) & CH <= ok(end);
    n = sum(IN, 2);
    use = n >= minB;
    if ~any(use), continue, end
    CHc = min(max(CH, 1), nCh);
    idx = CHc + (0:nB-1) * nCh;
    val = sum(Es(idx) .* IN, 2) ./ max(n, 1);
    ps = sum(z(CHc) .* IN, 2) ./ max(n, 1);
    vals = [vals; val(use)];  poss = [poss; ps(use)]; %#ok<AGROW>
end
[mx, k] = max(vals);
sc = mx / median(vals);  pos = poss(k);  nLines = numel(vals);
end
