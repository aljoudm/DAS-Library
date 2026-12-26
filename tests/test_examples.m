function tests = test_examples
%TEST_EXAMPLES  Every example runs: the Example block in the help of every public function, every ```matlab code block of README.md and docs/*.md (a block with "% not run" in its first line is skipped), and every Live Script of the toolbox.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
root = fileparts(fileparts(mfilename('fullpath')));
tc.TestData.root = root;
tc.TestData.oldPath = addpath(fullfile(root, 'toolbox'));
tc.TestData.oldDir = pwd;
set(0, 'DefaultFigureVisible', 'off');
end

function teardownOnce(tc)
cd(tc.TestData.oldDir);  path(tc.TestData.oldPath);  close all force;
end

function testHelpExamplesOfEveryPublicFunctionRun(tc)
f = dir(fullfile(tc.TestData.root, 'toolbox', '+dasim', '*.m'));
n = 0;
for i = 1:numel(f)
    name = erase(f(i).name, '.m');  code = helpExample(help("dasim." + name));
    tc.verifyNotEmpty(code, "dasim." + name + " has no Example block in its help.");
    if isempty(code), continue, end
    runCode(tc, code, "help of dasim." + name);  n = n + 1;
end
tc.verifyGreaterThanOrEqual(n, 15);
end

function testReadmeAndDocsCodeBlocksRun(tc)
files = [string(fullfile(tc.TestData.root, 'README.md')); string(fullfile({dir(fullfile(tc.TestData.root, 'docs', '**', '*.md')).folder}, {dir(fullfile(tc.TestData.root, 'docs', '**', '*.md')).name})).'];
n = 0;
for k = 1:numel(files)
    txt = string(fileread(files(k)));  blocks = regexp(txt, "```matlab\r?\n(.*?)```", 'tokens');
    code = "";                                   % the blocks of one page run in order in one workspace (a later block may use variables of an earlier one)
    for b = 1:numel(blocks)
        c = string(blocks{b}{1});
        if contains(extractBefore(c + newline, newline), "not run"), continue, end
        code = code + c + newline;  n = n + 1;
    end
    if strlength(code) > 0, runCode(tc, code, files(k)); end
end
tc.verifyGreaterThanOrEqual(n, 1, 'README.md has no runnable code block.');
end

function testLiveScriptsRun(tc)
% The Live Scripts are built from the plain .m sources in buildUtilities (buildtool examples). The sources run here; every source has its .mlx file.
src = [dir(fullfile(tc.TestData.root, 'buildUtilities', 'exampleSources', '*.m')); dir(fullfile(tc.TestData.root, 'buildUtilities', 'docSources', '*.m'))];
tc.verifyGreaterThanOrEqual(numel(src), 6);
for i = 1:numel(src)
    name = erase(src(i).name, '.m');
    hasMlx = isfile(fullfile(tc.TestData.root, 'toolbox', 'examples', name + ".mlx")) || isfile(fullfile(tc.TestData.root, 'toolbox', 'doc', name + ".mlx"));
    tc.verifyTrue(hasMlx, "no Live Script for the source " + name);
    runCode(tc, fileread(fullfile(src(i).folder, src(i).name)), "Live Script source " + src(i).name);
end
end

function code = helpExample(h)
L = splitlines(string(h));  i = find(strtrim(L) == "Example", 1);  code = "";
if isempty(i), return, end
j = i + 1;
while j <= numel(L) && strtrim(L(j)) ~= "" && ~startsWith(strtrim(L(j)), ["See also" "LIMITS"]), code = code + L(j) + newline;  j = j + 1; end
end

function runCode(tc, code, label)
% run in a clean function workspace; figures stay invisible; output is discarded
old = pwd;  tmp = tempname;  mkdir(tmp);  cd(tmp);  cleanup = onCleanup(@() cd(old));
try
    evalc("runBlock(code)");
catch err
    tc.verifyFail(label + " failed: " + err.message);
end
end

function runBlock(code__)
eval(code__);
end
