function thr = robustThreshold(scores, p)
%DASIM.INTERNAL.ROBUSTTHRESHOLD  exp(m + z s): m = median(ln scores), s = 1.4826 MAD(ln scores), z = one-sided normal point of 1-p. No score is removed.
scores = scores(:);
if any(~(scores > 0)), error('dasim:internal:badScores', 'Scores must be positive numbers (found zero, negative or NaN). Remove failed runs from the scores before calling this.'); end
l = log(scores);  m = median(l);  s = 1.4826 * median(abs(l - m));
z = sqrt(2) * erfcinv(2 * p);
thr = exp(m + z * s);
end
