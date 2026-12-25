% EX00_START_HERE  The shortest first run (about 10 seconds): a simulated runner on a 400 m fibre, and the detector finds where.
%   Run it from any folder:  ex00_start_here    Next: ex01_first_event.m, then the README.
addpath(fileparts(fileparts(mfilename('fullpath'))));        % the folder that contains +dasim
dev = dasim.device("generic", FiberLength=400, PulseRate=2000);      % a simulated instrument and a 400 m fibre
ev  = dasim.event("running", Position=150, Coupling=3);              % a strong runner, 150 m along the fibre
rec = dasim.simulate(dev, ev, Duration=2, Seed=1);                   % what the instrument would record
out = dasim.process(rec);                                            % optical signal -> stretch of the fibre
hit = dasim.detect(out);                                             % the strongest event: position and score
dasim.plotWaterfall(out, hit, Truth=rec.truth, Visible=~batchStartupOptionUsed);     % the picture: time against distance
fprintf('The runner was really at %.0f m. The detector found %.0f m, %.1f m away.\n', ev.Position, hit.position, abs(hit.position - ev.Position));
