function A = alarmsFromBlocks(Eb, p)
%ALARMSFROMBLOCKS  List of alarms (tracks) from block energies Eb [channels x blocks] (already divided by the channel baseline if one is used). Used by dasim.detect(Alarms=true).
%   p fields: LocalWindow (channels, half width of the neighbourhood median), Smooth (channels), Persist (blocks), MinSep (channels), Threshold (scalar on Z, or [] = take MaxAlarms strongest),
%   MaxAlarms, Join (channels between blocks that belong to one track; one empty block between two blocks of a track is allowed), Edge (channels at both ends that cannot give an alarm).
%   A: struct array sorted by score (descending): channel, block, blockRange [first last], score. Z = log(E / median of E over +-LocalWindow channels in the same block).
[nCh, nK] = size(Eb);
Z = log(Eb ./ max(movmedian(Eb, 2 * p.LocalWindow + 1, 1, 'Endpoints', 'shrink'), realmin) + 1e-12);
Z = movmean(Z, p.Smooth, 1);
if p.Persist > 1, Z = movmean(Z, p.Persist, 2); end
Z(1:p.Edge, :) = -Inf;  Z(nCh - p.Edge + 1:nCh, :) = -Inf;
pk = Z >= movmax(Z, 2 * p.MinSep + 1, 1) & isfinite(Z);
thr = p.Threshold;
if isempty(thr)
    v = sort(Z(pk), 'descend');  thr = -Inf;  if numel(v) >= p.MaxAlarms, thr = v(p.MaxAlarms) - eps; end
end
cand = pk & Z > thr;
trackOf = zeros(nCh, nK);  nT = 0;  tc = zeros(0, 1);  tb1 = zeros(0, 1);  tb2 = zeros(0, 1);  tz = zeros(0, 1);  tcb = zeros(0, 1);
for b = 1:nK
    cs = find(cand(:, b)).';
    for c = cs
        t = 0;
        for bb = b - 1:-1:max(1, b - 2)          % neighbouring blocks, one empty block allowed in between
            prev = find(cand(max(1, c - p.Join):min(nCh, c + p.Join), bb)) + max(1, c - p.Join) - 1;
            if ~isempty(prev), [~, ix] = min(abs(prev - c));  t = trackOf(prev(ix), bb);  break, end
        end
        if t == 0
            nT = nT + 1;  t = nT;  tc(t) = c;  tb1(t) = b;  tb2(t) = b;  tz(t) = Z(c, b);  tcb(t) = b;
        else
            tb2(t) = b;  if Z(c, b) > tz(t), tz(t) = Z(c, b);  tc(t) = c;  tcb(t) = b; end
        end
        trackOf(c, b) = t;
    end
end
[~, ord] = sort(tz, 'descend');  keep = false(nT, 1);
for i = ord(:).'
    clash = false;
    for j = find(keep).'
        if abs(tc(i) - tc(j)) < p.MinSep && tb1(i) <= tb2(j) + 1 && tb1(j) <= tb2(i) + 1, clash = true; break, end
    end
    keep(i) = ~clash;
end
idx = ord(keep(ord));
A = repmat(struct('channel', 0, 'block', 0, 'blockRange', [0 0], 'score', 0), numel(idx), 1);
for i = 1:numel(idx)
    j = idx(i);  A(i) = struct('channel', tc(j), 'block', tcb(j), 'blockRange', [tb1(j) tb2(j)], 'score', tz(j));
end
end
