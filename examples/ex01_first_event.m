% EX01_FIRST_EVENT  One walking person on a 2 km fibre: simulate, process, detect, plot, save the figure.
%
%   Run it from any folder:  ex01_first_event   (or: matlab -batch "run('examples/ex01_first_event.m')")
%   It needs no toolbox and does not clear the workspace. The figure is saved as a PNG in the
%   temporary folder; the path is printed.

addpath(fileparts(fileparts(mfilename('fullpath'))));        % the folder that contains +dasim

dev = dasim.device("generic", FiberLength=2000, PulseRate=2000);
ev  = dasim.event("walking", Position=800);
rec = dasim.simulate(dev, ev, Duration=2, Seed=1);
out = dasim.process(rec);
hit = dasim.detect(out);

fprintf('true position      %7.1f m\n', ev.Position);
fprintf('detected position  %7.1f m   (error %+.1f m)\n', hit.position, hit.position - ev.Position);
fprintf('detection score    %7.1f\n', hit.score);

fig = dasim.plotWaterfall(out, hit, Truth=rec.truth, Visible=~batchStartupOptionUsed);
file = fullfile(tempdir, 'ex01_first_event.png');
exportgraphics(fig, file, 'Resolution', 150);
fprintf('figure saved: %s\n', file);
