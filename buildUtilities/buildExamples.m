function buildExamples(outDir, srcDir)
%BUILDEXAMPLES  Turn plain-text example sources (%% sections, % text) into Live Scripts (.mlx) with the MATLAB Live Editor.
%   buildExamples(outDir, srcDir)   default srcDir: buildUtilities/exampleSources; outDir: toolbox/examples. Run from the repository root.
arguments
    outDir (1,1) string = fullfile("toolbox", "examples")
    srcDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'exampleSources')
end
if ~isfolder(outDir), mkdir(outDir); end
src = dir(fullfile(srcDir, '*.m'));
for k = 1:numel(src)
    f = fullfile(src(k).folder, src(k).name);  [~, nm] = fileparts(f);
    matlab.internal.liveeditor.openAndSave(char(f), char(fullfile(pwd, outDir, nm + ".mlx")));
    fprintf('built %s.mlx\n', nm);
end
end
