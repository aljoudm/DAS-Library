function buildExamples(outDir)
%BUILDEXAMPLES  Turn the example sources in buildUtilities/exampleSources into Live Scripts (.mlx) in outDir (default: toolbox/examples).
%   Needs the MATLAB Live Editor (desktop or -batch). Run from the repository root.
if nargin < 1, outDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox', 'examples'); end
if ~isfolder(outDir), mkdir(outDir); end
src = dir(fullfile(fileparts(mfilename('fullpath')), 'exampleSources', '*.m'));
for k = 1:numel(src)
    f = fullfile(src(k).folder, src(k).name);  [~, nm] = fileparts(f);
    matlab.internal.liveeditor.openAndSave(f, fullfile(outDir, [nm '.mlx']));
    fprintf('built %s.mlx\n', nm);
end
end
