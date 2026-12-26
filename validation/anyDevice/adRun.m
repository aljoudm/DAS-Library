function adRun(settingsCsv, resultCsv, ids)
%ADRUN  Run adRunOne for every setting; one CSV row is appended after each setting (an interruption loses nothing; settings that are already in the file are skipped).
%   adRun("validation/results/anydevice_settings.csv", "validation/results/anydevice_results.csv")
%   adRun(settingsCsv, resultCsv, ids)    only these IDs
T = readtable(settingsCsv, 'TextType', 'string');
if nargin < 3, ids = T.ID; end
done = [];
if isfile(resultCsv), done = readtable(resultCsv).ID; end
gs = warning('off', 'dasim:device:wavelengthNotUpdated');  restoreW = onCleanup(@() warning(gs));
for k = 1:numel(ids)
    if any(done == ids(k)), continue, end
    s = table2struct(T(T.ID == ids(k), :));
    try
        R = adRunOne(s);
    catch e
        R = struct('ID', s.ID, 'Status', "failed", 'StopId', "", 'StopMsg', "", 'Fail', "uncaught: " + string(e.identifier) + " " + string(e.message), 'Warn', "", 'Note', "");
    end
    writeRow(R, resultCsv);
    fprintf('ID %d: %s %s %s\n', R.ID, R.Status, R.StopId, R.Fail);
end
end

function writeRow(R, file)
t = struct2table(R, 'AsArray', true);
if ~isfile(file)
    writetable(t, file);
else
    old = readtable(file, 'TextType', 'string');
    f = fieldnames(R);
    if isequal(old.Properties.VariableNames, t.Properties.VariableNames)
        writetable(t, file, 'WriteMode', 'append');
    else                                           % a stopped setting has fewer fields: fill the missing ones with NaN / empty
        for j = 1:numel(old.Properties.VariableNames)
            v = old.Properties.VariableNames{j};
            if ~ismember(v, t.Properties.VariableNames)
                if isstring(old.(v)), t.(v) = ""; else, t.(v) = NaN; end
            end
        end
        t = t(:, old.Properties.VariableNames);
        writetable(t, file, 'WriteMode', 'append');
    end
end
end
