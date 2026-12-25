function Rp = devAttempt(root, number, what, variants, opts)
%DEVATTEMPT  One development attempt on the DEV recordings only (CROSS_BASELINE_RULES2.md section 6). Logs a row in validation/DETECTOR_ATTEMPTS.csv (also when the attempt is bad).
%   Rp = devAttempt(root, number, what, variants, Hid=0.05)   Scores every dev tile for the variants, thresholds by leave-one-recording-out, prints and logs the dev numbers.
arguments
    root (1,1) string
    number (1,1) double
    what (1,1) string
    variants (1,:) struct
    opts.Hid (1,1) double = 0.05
    opts.Log (1,1) logical = true
end
D = tileData(root);
Sc = tileScores(D, "dev", variants);
Rp = tileReport(D, Sc, variants, "dev", Hid=opts.Hid);
S = Rp.summary;  disp(S(:, {'variant','copy','units','detRate','foundRate','nearRate','chanceNear','quietTiles','alarms','faRate','auc','aucLo','aucHi'}));
if opts.Log
    f = fullfile(fileparts(mfilename('fullpath')), 'DETECTOR_ATTEMPTS.csv');
    e = S(S.copy == "either", :);
    L = table(repmat(number, height(e), 1), repmat(what, height(e), 1), e.variant, repmat(opts.Hid, height(e), 1), e.units, e.detRate, e.foundRate, e.nearRate, e.chanceNear, e.faRate, e.auc, ...
        'VariableNames', {'attempt','what','variant','hidTolerance','units','detectionAt5pct','foundWithin10m','nearWithin10m','chanceNear','faRateQuiet','auc'});
    if isfile(f), L = [readtable(f, 'TextType', 'string'); L]; end
    writetable(L, f);
end
end
