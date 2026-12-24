function R = runGateMoving(opts)
%RUNGATEMOVING  Gate for MOVING events (reported separately from the 180-run static gate, runGate, which is unchanged).
%   3 devices of runGate (limits 20 / 15 / 30 m) x walking, running, vehicle x 3 speeds (low, middle, high of dasim.internal.speedRange)
%   x 6 seeds, 400 m fibre, Position = 200 m at mid-recording, Duration 4 s, Direction alternates with the seed (+1, -1).
%   Rule written before the run: distance from the detected position to the TRUE PATH (dasim.comparePath) <= the device limit in at least 95 % of the runs,
%   and every event score above the highest background-only score of the same device (same seeds, no event).
%   Also reported (information only): distance to the position at the middle of the recording.
%   R.dPath, R.dMid (device x class x speed x seed), R.score, R.bg, R.limit.
arguments
    opts.Seeds (1,:) double = 1:6
    opts.Duration (1,1) double = 4
    opts.Print (1,1) logical = true
    opts.DetectArgs (1,:) cell = {}       % options of dasim.detect (default: none, the gate as before); used for both the events and the background
end
warning('off', 'dasim:device:wavelengthNotUpdated');
restore = onCleanup(@() warning('on', 'dasim:device:wavelengthNotUpdated'));
devs = {dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=10, Resolution=5, ChannelSpacing=1, PeakPower=0.2), ...
        dasim.device("generic", FiberLength=400, PulseRate=2000, GaugeLength=20, Wavelength=1310e-9, Attenuation=0.35)};
R.limit = [20 15 30];
R.classes = ["walking" "running" "vehicle"];
nD = 3;  nC = 3;  nV = 3;  nS = numel(opts.Seeds);
R.speeds = zeros(nC, nV);
for c = 1:nC
    r = dasim.internal.speedRange(R.classes(c));  R.speeds(c, :) = [r(1), mean(r), r(2)];
end
R.dPath = NaN(nD, nC, nV, nS);  R.dMid = R.dPath;  R.score = R.dPath;  R.pathLen = R.dPath;  R.bg = NaN(nD, nS);
for d = 1:nD
    for s = 1:nS
        seed = opts.Seeds(s);
        R.bg(d, s) = dasim.detect(dasim.process(dasim.simulate(devs{d}, [], Duration=opts.Duration, Seed=seed)), opts.DetectArgs{:}).score;
        dirn = 2 * (mod(s, 2) == 1) - 1;
        for c = 1:nC
            for v = 1:nV
                e = dasim.event(R.classes(c), Position=200, Speed=R.speeds(c, v), Direction=dirn);
                rec = dasim.simulate(devs{d}, e, Duration=opts.Duration, Seed=seed);
                hit = dasim.detect(dasim.process(rec), opts.DetectArgs{:});
                p = dasim.comparePath(hit, rec.truth);
                R.dPath(d, c, v, s) = p.DistanceToPath;  R.dMid(d, c, v, s) = p.DistanceToPosition;
                R.score(d, c, v, s) = hit.score;  R.pathLen(d, c, v, s) = diff(p.PathRange);
            end
        end
    end
end
lim = reshape(R.limit, [], 1, 1, 1);
R.withinPath = nnz(R.dPath <= lim) / numel(R.dPath);
R.withinMid  = nnz(R.dMid <= lim) / numel(R.dMid);
R.maxBg = max(R.bg, [], 2);
R.scoresAboveBg = all(R.score > reshape(R.maxBg, [], 1, 1, 1), 'all');
if opts.Print
    fprintf('\n   moving gate: %d runs, Duration %g s, %d seeds; limit per device [m]: %s\n', numel(R.dPath), opts.Duration, nS, mat2str(R.limit));
    fprintf('   %-3s %-8s %-6s %-9s %-11s %-12s %-12s %-10s\n', 'dev', 'class', 'm/s', 'path [m]', 'within path', 'median dPath', 'within mid', 'median dMid');
    for d = 1:nD
        for c = 1:nC
            for v = 1:nV
                a = squeeze(R.dPath(d, c, v, :));  b = squeeze(R.dMid(d, c, v, :));
                fprintf('   %-3d %-8s %-6.2f %-9.1f %-11s %-12.2f %-12s %-10.2f\n', d, R.classes(c), R.speeds(c, v), mean(R.pathLen(d, c, v, :)), ...
                    sprintf('%d/%d', nnz(a <= R.limit(d)), nS), median(a), sprintf('%d/%d', nnz(b <= R.limit(d)), nS), median(b));
            end
        end
    end
    fprintf('   within limit: distance to the path %.1f %%, distance to the mid-recording position %.1f %%; every score above the highest background: %d\n', ...
        100*R.withinPath, 100*R.withinMid, R.scoresAboveBg);
end
end
