function out = process(rec, opts)
%DASIM.PROCESS  Recover the local elongation dL(z,t) from a coherent recording.
%
%   out = dasim.process(rec)
%   out = dasim.process(rec, PositionCorrection=false)
%
%   Same algorithm as DAS-Simulation process_das.m (all steps in the complex domain, angle at the end):
%     1) reference removal   A(z,m) = Y(z,m) * conj(Y(z,1))      change since pulse 1
%     2) gauge differential  Z(z,m) = A(z+G,m) * conj(A(z,m))    only what happened between z and z+G
%     3) amplitude-weighted sum over one pulse length (Nw samples)
%     4) dL = angle(Z) / k_strain
%   The local phase change must stay within +-pi: |dL| < pi/k_strain (out.MaxDL).
%
%   PositionCorrection (default true): the causal pulse filter refers each sample to the delayed centre of
%   its pulse kernel, so positions come out too large by that delay: about Resolution/2 for a rectangular
%   pulse (slightly less: the centre of the kernel, 4.75 m at 10 m resolution and 2 m spacing) and about
%   1.85 x Resolution for the Gaussian pulse. true subtracts the delay of the kernel centre (out.PositionShift);
%   false returns the original positions (gauge centres), as process_das.m does.
%   Positions refer to the centre of the gauge: GaugeSamples*ChannelSpacing/2 after the first channel.
%   Verbose (default false) prints the original's summary lines.
%
%   out.dL [m] (single) [(N-G) x pulses]   out.z [m] positions   out.zUncorrected [m]   out.t [s]
%   out.rms [m]  std over time              out.act [m]  std after removing < ~5 Hz (locates events)
%   out.fs [Hz]  slow-time sampling rate    out.MaxDL [m]   out.PositionShift [m]   out.dev, out.PositionCorrection
%
%   Example
%     out = dasim.process(dasim.simulate(dasim.device("generic", FiberLength=200, PulseRate=1000), [], Duration=1, Seed=1));  size(out.dL)
%
%   LIMITS. For a measured recording use dasim.importRecording instead.
%
%   See also dasim.simulate, dasim.importRecording, dasim.detect.

arguments
    rec (1,1) struct
    opts.PositionCorrection (1,1) logical = true
    opts.Verbose (1,1) logical = false
end
if ~all(isfield(rec, {'field', 'z', 't', 'dev'}))
    error('dasim:process:badRecording', 'Input must be a recording from dasim.simulate. Run  rec = dasim.simulate(dev, ev)  and pass rec. (For a measured recording use dasim.importRecording instead of process.)');
end
dev = rec.dev;
G  = dev.GaugeSamples;
Nw = dev.WindowSamples;
Y  = rec.field;

A = Y .* conj(Y(:, 1));
Z = A(G+1:end, :) .* conj(A(1:end-G, :));
A = [];
Z = conv2(Z, ones(Nw, 1, 'single'), 'same');

out.dL = angle(Z) / dev.StrainPhaseFactor;
Z = [];
out.zUncorrected = rec.z(1:end-G) + G * dev.ChannelSpacing / 2;     % centre of the gauge actually used
out.z = out.zUncorrected;
out.PositionShift = 0;
if opts.PositionCorrection
    p  = dasim.internal.pulseShape(dev);
    kd = sum((0:numel(p)-1)' .* p.^2) / sum(p.^2) * dev.FineSpacing;   % delay of the kernel centre [m]
    out.PositionShift = kd;
    out.z = out.zUncorrected - kd;
end
out.t   = rec.t;
out.fs  = dev.PulseRate;
out.rms = std(out.dL, 0, 2);

K = round(dev.PulseRate / 5);                           % remove slow components (< ~5 Hz)
out.act = std(out.dL - movmean(out.dL, K, 2), 0, 2);
out.MaxDL = pi / dev.StrainPhaseFactor;
out.dev = dev;
out.PositionCorrection = opts.PositionCorrection;

if opts.Verbose
    fprintf('process: gauge = %.0f m (%d samples), window = %d samples\n', dev.GaugeLength, G, Nw);
    fprintf('process: max measurable |dL| = %.0f nm\n', out.MaxDL*1e9);
    fprintf('process: background activity ~ %.2f nm rms\n', median(out.act)*1e9);
    if opts.PositionCorrection, fprintf('process: positions shifted by -%.2f m (centre of the pulse kernel)\n', out.PositionShift); end
end
end
