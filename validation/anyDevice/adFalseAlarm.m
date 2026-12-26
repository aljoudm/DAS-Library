function adFalseAlarm(settingsCsv, resultCsv)
%ADFALSEALARM  False-alarm rate near its target when the threshold is calibrated for the same device (rules, check F).
%   Subset: the first 20 random settings (ID 1-200), in order of ID, that the rules do not predict to stop, have PulseRate >= 500 Hz (so that the default band 8-200 Hz is allowed)
%   and at most 1e6 samples (channels x pulses) in a recording of 0.5 s. Per setting: calibrateThreshold (FalseAlarmRate 0.05, 99 runs, 0.5 s), then 200 NEW quiet
%   recordings (other seeds, spaced by 10); a false alarm is a score above the threshold.  One CSV row per setting, written when the setting is done.
T = readtable(settingsCsv, 'TextType', 'string');
T = T(T.ID <= 200, :);
sel = [];
for i = 1:height(T)
    s = table2struct(T(i, :));
    if adExpectStop(s) ~= "" || s.PulseRate < 500, continue, end
    try, dev = adMakeDev(s); catch, continue, end
    if dev.NumChannels * (2 * round(0.5 * dev.PulseRate / 2)) > 1e6, continue, end
    sel(end+1) = s.ID; %#ok<AGROW>
    if numel(sel) == 20, break, end
end
done = [];  if isfile(resultCsv), done = readtable(resultCsv).ID; end
gs = warning('off', 'dasim:device:wavelengthNotUpdated');  restoreW = onCleanup(@() warning(gs));
fprintf('false-alarm subset: %s\n', mat2str(sel));
for id = sel
    if any(done == id), continue, end
    s = table2struct(T(T.ID == id, :));  dev = adMakeDev(s);
    row = struct('ID', id, 'Target', 0.05, 'CalRuns', 99, 'NewRuns', 200, 'Threshold', NaN, 'Alarms', NaN, 'Rate', NaN, 'Lo', NaN, 'Hi', NaN, 'Error', "");
    try
        cal = dasim.calibrateThreshold(dev, FalseAlarmRate=0.05, NumRuns=99, Duration=0.5, SeedStart=2000000 + 1000 * id);
        row.Threshold = cal.Threshold;  k = 0;
        for j = 1:200
            o = dasim.process(dasim.simulate(dev, [], Duration=0.5, Seed=3000000 + 1000 * id + 10 * j));
            h = dasim.detect(o, Threshold=cal.Threshold);
            k = k + double(h.score > cal.Threshold);
        end
        [lo, hi] = adWilson(k, 200);
        row.Alarms = k;  row.Rate = k / 200;  row.Lo = lo;  row.Hi = hi;
    catch e
        row.Error = string(e.identifier) + " " + string(e.message);
    end
    t = struct2table(row, 'AsArray', true);
    if isfile(resultCsv), writetable(t, resultCsv, 'WriteMode', 'append'); else, writetable(t, resultCsv); end
    fprintf('ID %d: %d/200 false alarms %s\n', id, row.Alarms, row.Error);
end
end
