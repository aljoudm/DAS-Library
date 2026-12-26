function plan = buildfile
%BUILDFILE  Tasks of the DAS Simulation Toolbox:  buildtool check | test | testSlow | examples | package
%   buildtool test        fast tests (about 1 minute)
%   buildtool testSlow    also the slow tests of tests/slow (about 15 minutes)
%   buildtool examples    Live Scripts (.mlx) from buildUtilities/exampleSources and buildUtilities/docSources
%   buildtool package     release/DAS_Simulation_Toolbox.mltbx (contains toolbox/ only)
import matlab.buildtool.tasks.*
plan = buildplan(localfunctions);
if ~isempty(meta.class.fromName("matlab.buildtool.tasks.CodeIssuesTask"))      % CodeIssuesTask exists from R2023a
    plan("check") = CodeIssuesTask("toolbox", Description="Static code analysis of the toolbox folder");
end
plan("test") = TestTask("tests", IncludeSubfolders=false, Description="Fast tests");
plan("testSlow") = TestTask("tests", IncludeSubfolders=true, Description="All tests including the slow ones");
plan.DefaultTasks = "test";
end

function examplesTask(~)
% Live Scripts from the plain-text sources
addpath("buildUtilities");
buildExamples(fullfile("toolbox", "examples"));
buildExamples(fullfile("toolbox", "doc"), fullfile("buildUtilities", "docSources"));
end

function packageTask(~)
% Package toolbox/ as release/DAS_Simulation_Toolbox.mltbx
addpath("buildUtilities", "toolbox");
packageToolbox();
end
