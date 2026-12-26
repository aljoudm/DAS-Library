function [lo, hi] = adWilson(k, n)
%ADWILSON  95 % Wilson interval for k of n.
z = 1.96;  p = k / n;
c = (p + z^2 / (2*n)) / (1 + z^2 / n);
w = z * sqrt(p*(1-p)/n + z^2/(4*n^2)) / (1 + z^2 / n);
lo = max(0, c - w);  hi = min(1, c + w);
end
