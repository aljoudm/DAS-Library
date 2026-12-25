function Z = alarmField(Eb, p)
%ALARMFIELD  Alarm evidence Z [channels x blocks] from block energies Eb (already divided by the channel baseline if one is used): log(E / median of E over +-LocalWindow channels of the same block),
%   smoothed over Smooth channels and Persist blocks; the first and last Edge channels are -Inf. Used by dasim.detect(Alarms=true) and by validation/multiAlarm.m.
nCh = size(Eb, 1);
Z = log(Eb ./ max(movmedian(Eb, 2 * p.LocalWindow + 1, 1, 'Endpoints', 'shrink'), realmin) + 1e-12);
Z = movmean(Z, p.Smooth, 1);
if p.Persist > 1, Z = movmean(Z, p.Persist, 2); end
Z(1:p.Edge, :) = -Inf;  Z(nCh - p.Edge + 1:nCh, :) = -Inf;
end
