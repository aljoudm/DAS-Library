function ci = wilson(k, n)
%WILSON  95 % Wilson score interval for a proportion k/n (base MATLAB).
%   ci = dasim.internal.wilson(k, n)  ->  [low high]
%   Valid also for k = 0 and k = n (unlike the plain normal interval).
z = 1.959963984540054;
p = k / n;
denom  = 1 + z^2/n;
centre = (p + z^2/(2*n)) / denom;
half   = z * sqrt(p*(1 - p)/n + z^2/(4*n^2)) / denom;
ci = [max(0, centre - half), min(1, centre + half)];
end
