function lim = adPosLimit(dev, w, path, z)
%ADPOSLIMIT  Limit of the position error [m]: max(gauge, resolution) + width/2 + 2 channel spacings; plus 8 channels (dasim.detect leaves them out) when the event is within that zone of an end.
lim = max(dev.GaugeLength, dev.Resolution) + w / 2 + 2 * dev.ChannelSpacing;
p = path(:);  zi = z(:);
if any(p - zi(1) < lim + 8 * dev.ChannelSpacing) || any(zi(end) - p < lim + 8 * dev.ChannelSpacing)
    lim = lim + 8 * dev.ChannelSpacing;
end
end
