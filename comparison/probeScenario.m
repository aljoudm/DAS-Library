function probeScenario(script, origRoot, dasimRoot, outDir, outMat)
%PROBESCENARIO  Run one comparison script 5 times (timed), once under the profiler, and record what it executed. Used by measureComparison, in a fresh MATLAB process.
here = fileparts(mfilename('fullpath'));  addpath(here);
t = zeros(1, 5);
for i = 1:5
    t0 = tic;  runOnce(script, origRoot, dasimRoot, outDir);  t(i) = toc(t0);   % toc(t0): the original engine calls tic itself, which resets the global timer
end
profile on;  runOnce(script, origRoot, dasimRoot, outDir);  profile off;
ft = profile('info').FunctionTable;
files = unique(string({ft.FileName}));  files = strrep(files, "\", "/");
roots = strrep([string(origRoot), string(dasimRoot)], "\", "/");
keep = false(size(files));
for r = roots, keep = keep | startsWith(files, r, "IgnoreCase", true); end
files = files(keep);
dr = strrep(string(dasimRoot), "\", "/");
files = files(~startsWith(files, dr + "/comparison", "IgnoreCase", true) & ~startsWith(files, dr + "/validation", "IgnoreCase", true));
lines = 0;  lits = 0;
for f = files(:).'
    txt = string(fileread(f));  L = splitlines(txt);
    L = regexprep(L, '%.*$', '');                                  % comments (a % inside a string is rare in these files)
    L = regexprep(L, '''[^'']*''', '''''');  L = regexprep(L, '"[^"]*"', '""');   % strings
    code = L(strtrim(L) ~= "");
    lines = lines + numel(code);
    tok = regexp(strjoin(code, newline), '(?<![\w.])\d+\.?\d*(?:[eE][+-]?\d+)?', 'match');
    v = str2double(tok);  lits = lits + nnz(~ismember(v, [0 1 2]));
end
lu = license('inuse');  inuse = string({lu.feature});  inuse = inuse(~ismember(lower(inuse), "matlab"));
res = struct('times', t, 'files', {cellstr(files)}, 'nFiles', numel(files), 'codeLines', lines, 'literals', lits, 'toolboxes', {cellstr(inuse)}); %#ok<NASGU>
save(outMat, 'res');
end
