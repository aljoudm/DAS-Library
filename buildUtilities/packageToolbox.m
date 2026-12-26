function packageToolbox()
%PACKAGETOOLBOX  Package toolbox/ as release/DAS_Simulation_Toolbox.mltbx from the project file dasSimulation.prj (run from the repository root).
root = pwd;
rel = fullfile(root, "release");  if ~isfolder(rel), mkdir(rel); end
opts = matlab.addons.toolbox.ToolboxOptions(fullfile(root, "dasSimulation.prj"));
opts.OutputFile = fullfile(rel, "DAS_Simulation_Toolbox.mltbx");
if string(opts.ToolboxVersion) ~= dasim.version()
    error('packageToolbox:version', 'dasSimulation.prj has version %s, dasim.version is %s: make them equal.', opts.ToolboxVersion, dasim.version());
end
matlab.addons.toolbox.packageToolbox(opts);
fprintf("packaged %s\n", opts.OutputFile);
end
