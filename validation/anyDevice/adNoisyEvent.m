function [found, ratio, clear, wrong] = adNoisyEvent(hit, tr, dev, z)
%ADNOISYEVENT  Noisy recording: is the detected position near an event (found), is some event "clear" (smoothed band energy at the event >= 2 x the largest smoothed energy outside the event zone, searched channels only),
%   and is a clear event at the wrong position (wrong)? Limits: rules, check P.
found = 0;  ratio = 0;  clear = 0;
E = movmean(hit.E(:), hit.Smooth);  zz = z(:);  ed = hit.EdgeChannels;  searched = false(size(E));  searched(ed+1:end-ed) = true;
for i = 1:numel(tr)
    lim = adPosLimit(dev, tr(i).Width, tr(i).Path, zz);
    cp = dasim.comparePath(hit, tr(i));
    if cp.DistanceToPath <= lim, found = 1; end
    p = tr(i).Path(tr(i).OnFiber);  if isempty(p), p = tr(i).Path; end
    inside = zz >= min(p) - lim & zz <= max(p) + lim;
    near = zz >= min(p) - lim - tr(i).Width - 2 * dev.GaugeLength & zz <= max(p) + lim + tr(i).Width + 2 * dev.GaugeLength;
    if any(inside & searched) && any(~near & searched)
        ratio = max(ratio, max(E(inside & searched)) / max(E(~near & searched)));
    end
end
clear = double(ratio >= 2);
wrong = double(clear == 1 && found == 0);
end
