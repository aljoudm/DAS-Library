function T = librarySize(origRoot, dasimRoot)   % dasimRoot = the toolbox folder (the one that contains +dasim)
%LIBRARYSIZE  Non-blank, non-comment lines of .m files: all of dasim (+dasim, tests and examples excluded) and the original folders it replaces.
%   Original: the frozen engine (third_party/das_engine, every file) and the window/waveform helpers (src/das/das_window.m, das_waveform.m).
arguments
    origRoot (1,1) string
    dasimRoot (1,1) string
end
dasimFiles = string({dir(fullfile(dasimRoot, '+dasim', '**', '*.m')).folder}) + filesep + string({dir(fullfile(dasimRoot, '+dasim', '**', '*.m')).name});
d1 = dir(fullfile(origRoot, 'third_party', 'das_engine', '*.m'));
engine = string({d1.folder}) + filesep + string({d1.name});
helpers = fullfile(origRoot, 'src', 'das', ["das_window.m" "das_waveform.m"]);
T = table(["dasim (+dasim, all files)"; "original engine (das_engine, all files)"; "original window + waveform helpers"; "original engine + helpers"], ...
          [numel(dasimFiles); numel(engine); numel(helpers); numel(engine) + numel(helpers)], ...
          [count(dasimFiles); count(engine); count(helpers); count(engine) + count(helpers)], ...
          'VariableNames', {'what','files','codeLines'});
end
function n = count(files)
if isstring(files) && ~isscalar(files), n = sum(arrayfun(@count, files)); return, end
if isnumeric(files), n = files; return, end
L = splitlines(string(fileread(files)));  L = strtrim(L);
n = nnz(L ~= "" & ~startsWith(L, "%"));
end
