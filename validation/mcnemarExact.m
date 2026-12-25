function [p, b, c] = mcnemarExact(a1, a2)
%MCNEMAREXACT  Exact two-sided McNemar test for paired outcomes (logical vectors): b = only a1 correct, c = only a2 correct.
b = sum(a1 & ~a2);  c = sum(~a1 & a2);  n = b + c;
if n == 0, p = 1; return, end
k = 0:min(b, c);
p = min(1, 2 * sum(exp(gammaln(n + 1) - gammaln(k + 1) - gammaln(n - k + 1) - n * log(2))));
end
