function w = spatialWidth(Xb, fs, ic, spacing)
%SPATIALWIDTH  Full width at half maximum [m] of the band energy across channels, at the time of maximum energy.
%   w = spatialWidth(Xb, fs, ic, spacing)   Xb [channel x time] band-passed 8-200 Hz at fs; ic = channel of the event.
%   Profile = mean x^2 over 0.5 s around the time where the energy of channel ic (0.25 s smoothed) is largest; the width is the
%   number of contiguous channels around the profile maximum (searched within 5 channels of ic) above half of it, times spacing.
e2 = movmean(double(Xb(ic, :)).^2, max(3, round(0.25*fs)));
[~, k] = max(e2);
h = round(0.25*fs);
a = max(1, k - h);  b = min(size(Xb, 2), k + h);
prof = mean(double(Xb(:, a:b)).^2, 2);
cand = max(1, ic-5):min(numel(prof), ic+5);
[mx, q] = max(prof(cand));  q = cand(q);
lo = q;  while lo > 1 && prof(lo-1) >= mx/2, lo = lo - 1; end
hi = q;  while hi < numel(prof) && prof(hi+1) >= mx/2, hi = hi + 1; end
w = (hi - lo + 1) * spacing;
end
