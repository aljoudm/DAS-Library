function ref = make_reference(srcDir, outFile, srcCommit)
% MAKE_REFERENCE  Run the ORIGINAL DAS-Simulation engine once and save a small reference.
%
%   make_reference(srcDir)                  srcDir = folder of the original DAS-Simulation clone
%   make_reference(srcDir, outFile, srcCommit)
%
%   The original engine is only READ (added to the path, never edited). Parameters:
%   struct('L',2000,'PRF',2000,'Npulses',2000,'seed',42). Saved: parameters, event definitions,
%   the recovered elongation dL at the event channels, and the activity map act.
%   This file is used by the tests of Step 2; it is NOT part of the library.

if nargin < 2 || isempty(outFile), outFile = fullfile(fileparts(mfilename('fullpath')), 'ref_original_L2000_seed42.mat'); end
if nargin < 3, srcCommit = 'unknown'; end
srcSrc = fullfile(srcDir, 'src');
assert(isfolder(srcSrc), 'make_reference:src', 'Folder not found: %s', srcSrc);

oldPath = addpath(srcSrc);
cleaner = onCleanup(@() path(oldPath));

args = struct('L', 2000, 'PRF', 2000, 'Npulses', 2000, 'seed', 42);
log = evalc('P = params(args); F = fiber_model(P); ev = define_events(P); W = simulate_waterfall(P, F, ev); D = detector(P, W, ''coherent''); R = process_das(P, D);'); %#ok<NASGU>

ref = struct();
ref.args      = args;
ref.matlab    = version;
ref.srcCommit = srcCommit;
ref.engineLog = log;

% scalar parameters (everything numeric and scalar in P)
fn = fieldnames(P);
for i = 1:numel(fn)
    v = P.(fn{i});
    if (isnumeric(v) && isscalar(v)) || ischar(v)
        ref.P.(fn{i}) = v;
    end
end

% events: name, z0, w, dL(t)
for i = 1:numel(ev)
    ref.ev(i).name = ev(i).name;
    ref.ev(i).type = ev(i).type;
    ref.ev(i).z0   = ev(i).z0;
    ref.ev(i).w    = ev(i).w;
    ref.ev(i).dL   = ev(i).dL;
end

% outputs: act on every channel, dL on the channels within 30 m of each event
ref.z   = R.z(:);
ref.t   = R.t(:);
ref.act = R.act(:);
for i = 1:numel(ev)
    idx = find(abs(R.z(:) - ev(i).z0) <= 30);
    ref.ch(i).idx = idx;
    ref.ch(i).z   = R.z(idx);
    ref.ch(i).dL  = R.dL(idx, :);
end

% rest-state check values: mean power of the fiber at rest (first trace, no events) is not
% needed here; keep the first noisy traces of the waterfall at the event channels instead
ref.Y1 = D.Y(round(ev(1).z0 / P.dz_adc) + (-2:2), 1:5);

save(outFile, 'ref', '-v7');
end
