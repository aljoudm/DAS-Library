function packageToolbox()
%PACKAGETOOLBOX  Package toolbox/ as release/DAS_Simulation_Toolbox.mltbx (run from the repository root).
root = pwd;
rel = fullfile(root, "release");  if ~isfolder(rel), mkdir(rel); end
guid = "6b0d3f5e-3c1a-4c55-9d2e-5f0c1e7a9b41";
opts = matlab.addons.toolbox.ToolboxOptions(fullfile(root, "toolbox"), guid);
opts.ToolboxName = "DAS Simulation Toolbox";
opts.ToolboxVersion = "0.1.0";
opts.Summary = "Simulate phase-sensitive OTDR (DAS) recordings of intrusion events, read recordings, and test detectors.";
opts.Description = "Namespace dasim. Simulates an interrogator and a fibre with events, imports measured recordings, detects events, and evaluates detectors against labels. Base MATLAB only.";
opts.AuthorName = "Aljoud Almousa";
opts.ToolboxGettingStartedGuide = fullfile(root, "toolbox", "doc", "GettingStarted.mlx");
opts.ToolboxFiles = string(fullfile(root, "toolbox"));
opts.MinimumMatlabRelease = "R2026a";      % the only release the tests were run on so far (see docs/PLAN_STRUCTURE.md)
opts.MaximumMatlabRelease = "";
opts.OutputFile = fullfile(rel, "DAS_Simulation_Toolbox.mltbx");
matlab.addons.toolbox.packageToolbox(opts);
fprintf("packaged %s\n", opts.OutputFile);
end
