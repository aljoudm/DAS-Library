function R = measureComparison(origRoot, dasimRoot)
%MEASURECOMPARISON  Numbers for comparison/RULES.md: original engine (read only) against dasim, scenarios A (one walking event) and B (small labelled data set).
%   R = measureComparison("<folder of the original full-das repository>", "<folder of this library>")
%   Starts fresh MATLAB processes (matlab -batch) for the timings; needs about 10 minutes. Writes results/comparison_*.csv.
arguments
    origRoot (1,1) string
    dasimRoot (1,1) string
end
here = fileparts(mfilename('fullpath'));  out = fullfile(here, 'results');  if ~isfolder(out), mkdir(out); end
work = fullfile(tempdir, 'comparison_work');  if ~isfolder(work), mkdir(work); end
exe = fullfile(matlabroot, 'bin', 'matlab');
scripts = ["orig_walking" "dasim_walking" "orig_dataset" "dasim_dataset"];
S = struct();
for s = scripts
    mf = fullfile(work, s + ".mat");
    cmd = sprintf('"%s" -batch "probeScenario(''%s'', ''%s'', ''%s'', ''%s'', ''%s'')"', exe, s, origRoot, dasimRoot, strrep(work, '\', '/'), strrep(mf, '\', '/'));
    cmd = strrep(cmd, 'probeScenario(', "addpath('" + strrep(here, '\', '/') + "'); outDir = '" + strrep(work, '\', '/') + "'; origRoot = '" + origRoot + "'; dasimRoot = '" + dasimRoot + "'; probeScenario(");
    [st, txt] = system(cmd);  if st ~= 0, error('probe %s failed: %s', s, txt); end
    S.(s) = load(mf).res;
    L = splitlines(string(fileread(fullfile(here, s + ".m"))));  L = L(strtrim(L) ~= "" & ~startsWith(strtrim(L), "%"));
    S.(s).userLines = numel(L);
end
% ---- table 1: per scenario and tool
rows = {};
for s = scripts
    r = S.(s);
    rows(end+1, :) = {s, r.userLines, r.nFiles, r.codeLines, r.literals, strjoin(string(r.toolboxes), ' + '), median(r.times), min(r.times), max(r.times), strjoin(compose('%.2f', r.times), ' ')}; %#ok<AGROW>
end
T1 = cell2table(rows, 'VariableNames', {'script','userLines','filesExecuted','codeLinesOfThoseFiles','numericLiterals','toolboxesCheckedOut','timeMedian_s','timeMin_s','timeMax_s','fiveRuns_s'});
disp(T1);  writetable(T1, fullfile(out, 'comparison_scenarios.csv'));

% ---- settings reachable by an argument (checked by calling)
addpath(dasimRoot);  addpath(fullfile(origRoot, 'src'));  setup_paths();
src = fileread(fullfile(origRoot, 'src', 'das', 'das_window.m'));
cfgFields = unique(string(regexp(src, 'cfg\.(\w+)', 'tokens')).');   % fields of cfg read by the original helper
cfgFields = string(cfgFields);
fprintf('das_window reads cfg fields: %s\n', strjoin(cfgFields, ', '));
items = ["event type" "event position" "coupling" "step interval" "ring frequency" "fibre length" "pulse rate" "duration" "gauge length" "seed" ...
         "windows per class" "class list" "position changes between windows" "output rate" "train/validation/test split"];
orig = [true false true false false any(cfgFields == "L_win_m") any(cfgFields == "PRF_hz") any(cfgFields == "T_win_s") false true  false false false any(cfgFields == "fs_win_hz") false];
d = true(1, numel(items));
try
    dv = dasim.device("generic", FiberLength=250, PulseRate=1000, GaugeLength=8);  d(6) = dv.FiberLength == 250;  d(7) = dv.PulseRate == 1000;  d(9) = dv.GaugeLength == 8;
    e = dasim.event("walking", Position=123, Coupling=0.5, Params=struct('StepInterval', 0.7, 'RingFrequency', 33));
    d(2) = e.Position == 123;  d(3) = e.Coupling == 0.5;  d(4) = e.Params.StepInterval == 0.7;  d(5) = e.Params.RingFrequency == 33;
    rc = dasim.simulate(dasim.device("generic", FiberLength=100, PulseRate=2000), dasim.event("walking", Position=50), Duration=0.5, Seed=3);
    d(8) = abs(rc.Duration - 0.5) < 1e-9;  d(10) = rc.Seed == 3;
catch err
    warning('check failed: %s', err.message);
end
% dataset arguments: look at the real behaviour (small calls)
dvs = dasim.device("generic", FiberLength=120, PulseRate=2000);  f = fullfile(work, 'chk.h5');
i1 = dasim.makeDataset(dvs, f, WindowsPerClass=3, Classes=["walking" "vehicle"], Seed=2, Duration=0.5, OutputRate=250, Margin=20, Moving=false);
L = i1.Table;
d(11) = height(L) == 6;  d(12) = numel(unique(L.class)) == 2;  d(13) = numel(unique(L.position_m)) > 1;  d(14) = abs(i1.fs - 250) < 1;  d(15) = ismember("split", string(L.Properties.VariableNames)) && numel(unique(L.split)) == 3;
T2 = table(items(:), orig(:), d(:), 'VariableNames', {'setting','originalByArgument','dasimByArgument'});
disp(T2);  fprintf('settable by an argument: original %d of 10 (A) / %d of 15 (B); dasim %d of 10 / %d of 15\n', sum(orig(1:10)), sum(orig), sum(d(1:10)), sum(d));
writetable(T2, fullfile(out, 'comparison_settings.csv'));

% ---- output difference, scenario A: same waveform in both engines, gauge sensitivity
rows = {};
for g = [4 10 20; 20 20 20].'          % column 1: gauge on both sides; column 2: original stays at 20 m
end
gs = [4 10 20];
for gi = 1:numel(gs)
    for og = [gs(gi) 20]
        [rel, zo, so, zd, sd] = oneA(gs(gi), og);
        rows(end+1, :) = {gs(gi), og, rel, zo, so, zd, sd}; %#ok<AGROW>
    end
end
T3 = cell2table(rows, 'VariableNames', {'dasimGauge_m','originalGauge_m','relDiffRecoveredDL','origPosition_m','origScore','dasimPosition_m','dasimScore'});
disp(T3);  writetable(T3, fullfile(out, 'comparison_gauge_sensitivity.csv'));

% ---- scenario B outputs
Do = load(fullfile(work, 'orig_set.mat'));  Dd = dasim.readDataset(fullfile(work, 'set.h5'));
lo = Do.labels;  ld = Dd.labels;
rmsO = squeeze(max(std(double(Do.dL), 0, 2), [], 3)) * 1e9;               % window x 1: max over channels of the std over time [nm]
rmsD = squeeze(max(std(double(Dd.dL), 0, 2), [], 3)) * 1e9;
cls = string(lo.cls);  clsD = string(ld.class);
rows = {};
for c = unique(cls, 'stable').'
    rows(end+1, :) = {c, median(rmsO(cls == c)), median(rmsD(clsD == c)), median(lo.snr(cls == c)), median(ld.snr_db(clsD == c))}; %#ok<AGROW>
end
T4 = cell2table(rows, 'VariableNames', {'class','origMedianMaxRms_nm','dasimMedianMaxRms_nm','origMedianSNR_dB','dasimMedianSNR_dB'});
disp(T4);  writetable(T4, fullfile(out, 'comparison_dataset_outputs.csv'));
vo = nnz(varfun(@(x) numel(unique(x)) > 1, lo(:, setdiff(lo.Properties.VariableNames, {'id','cls'})), 'OutputFormat', 'uniform'));
vd = nnz(varfun(@(x) numel(unique(x(~ismissing(x)))) > 1, ld(:, setdiff(ld.Properties.VariableNames, {'id','window','class','profile','split'})), 'OutputFormat', 'uniform'));
fprintf('array size original %s, dasim %s (window x time x channel)\n', mat2str(size(Do.dL)), mat2str(size(Dd.dL)));
% determinism: the same script twice into two folders
w2 = fullfile(work, 'again');  if ~isfolder(w2), mkdir(w2); end
runOnce('orig_dataset', origRoot, dasimRoot, w2);  runOnce('dasim_dataset', origRoot, dasimRoot, w2);
Do2 = load(fullfile(w2, 'orig_set.mat'));  Dd2 = dasim.readDataset(fullfile(w2, 'set.h5'));
detO = isequal(Do.dL, Do2.dL);  detD = isequal(Dd.dL, Dd2.dL);
fprintf('same script twice, identical arrays: original %d, dasim %d\n', detO, detD);
fprintf('label columns written: original %d, dasim %d; columns that vary between the 18 windows: original %d, dasim %d\n', width(lo), width(ld), vo, vd);
T5 = librarySize(origRoot, dasimRoot);  disp(T5);  writetable(T5, fullfile(out, 'comparison_library_size.csv'));
R = struct('scenarios', T1, 'settings', T2, 'gauge', T3, 'datasetOutputs', T4, 'size', T5, 'deterministic', [detO detD]);
end

function [rel, zo, so, zd, sd] = oneA(gDasim, gOrig)
% the original engine step by step (as das_window), with the elongation waveform of its own das_waveform; dasim gets that waveform as a custom event
PRF = 2000;  Np = 4000;  L = 300;  seed = 1;
P = params(struct('L', L, 'PRF', PRF, 'Npulses', Np, 'seed', seed, 'gauge', gOrig));
F = fiber_model(P);
s = RandStream('Threefry', 'Seed', seed + 1e6);  z0 = L/2;
[dL, w] = das_waveform('walking', P.t_slow, s, 1);
ev = struct('name', 'walking', 'type', 'walking', 'z0', z0, 'w', w, 'dL', dL);
ev.phi_t = P.k_strain * dL;  ev.ramp = min(max((P.z_fine(:) - (z0 - ev.w / 2)) / ev.w, 0), 1);
Wf = simulate_waterfall(P, F, ev);  D = detector(P, Wf, 'coherent');  Ro = process_das(P, D);
act = Ro.act(:);  [mx, k] = max(act);  so = mx / median(act);  zo = Ro.z(k);
dev = dasim.device("generic", FiberLength=L, PulseRate=PRF, GaugeLength=gDasim);
rec = dasim.simulate(dev, dasim.event("custom", Position=z0, Width=w, Waveform=double(dL)), Duration=Np/PRF, Seed=seed);
out = dasim.process(rec, PositionCorrection=false);
n = min(size(out.dL, 1), size(Ro.dL, 1));
a = double(out.dL(1:n, :));  b = double(Ro.dL(1:n, :));
rel = norm(a(:) - b(:)) / norm(b(:));
h = dasim.detect(dasim.process(rec));  zd = h.position;  sd = h.score;
end
