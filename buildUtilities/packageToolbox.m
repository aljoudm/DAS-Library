function packageToolbox()
%PACKAGETOOLBOX  Package toolbox/ as release/DAS_Simulation_Toolbox.mltbx with ToolboxOptions (run from the repository root).
%   Only the folder toolbox/ goes into the package. The metadata is set here; the version is that of dasim.version.
root = pwd;
tb = fullfile(root, "toolbox");
rel = fullfile(root, "release");  if ~isfolder(rel), mkdir(rel); end
opts = matlab.addons.toolbox.ToolboxOptions(tb, "6b0d3f5e-3c1a-4c55-9d2e-5f0c1e7a9b41");
opts.ToolboxName = "DAS Simulation Toolbox";
opts.ToolboxVersion = char(dasim.version());
opts.AuthorName = "A. Almousa";
opts.Summary = "Simulate phase-sensitive OTDR (DAS) recordings of intrusion events, read recordings, and test detectors.";
opts.Description = "Namespace dasim. Simulates an interrogator and a fibre with events, imports measured recordings, detects events, and evaluates detectors against labelled recordings. Base MATLAB only.";
opts.ToolboxImageFile = fullfile(root, "images", "dasSimulation.png");
opts.ToolboxGettingStartedGuide = fullfile(tb, "doc", "GettingStarted.mlx");
opts.MinimumMatlabRelease = "R2022a";
opts.OutputFile = fullfile(rel, "DAS_Simulation_Toolbox.mltbx");
matlab.addons.toolbox.packageToolbox(opts);
fprintf("packaged %s\n", opts.OutputFile);
end
