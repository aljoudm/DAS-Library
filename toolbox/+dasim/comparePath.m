function r = comparePath(hit, truth)
%DASIM.COMPAREPATH  Compare a detected position with the true path of an event (moving or not).
%
%   r = dasim.comparePath(hit, rec.truth(1))
%
%   hit    from dasim.detect (hit.position, metres in window coordinates, the same as truth.Path)
%   truth  one entry of rec.truth
%
%   r.HitPosition       detected position [m]
%   r.PathRange         [min max] of the path while the event is on the fibre [m]
%   r.InsidePathRange   true if the hit is within PathRange widened by half the event width
%   r.DistanceToPath    distance from the hit to the nearest point of the path [m] (0 inside the range)
%   r.MeanPath          energy-weighted mean of the path position, weights |dL(t)|^2 (where the source spent its energy) [m]
%   r.DistanceToMeanPath, r.DistanceToPosition   distance to MeanPath, and to truth.Position (mid-recording) [m]
%   For an event that stays, all three distances are the ordinary position error.
%   WHAT IT MEANS: detect gives one position for the whole recording. For a moving event it is a point of the path (DistanceToPath
%   small) but not a position at a time; DistanceToPosition can be as large as half of the path length.
%
%   Example
%     rec = dasim.simulate(dasim.device("generic", FiberLength=200, PulseRate=1000), dasim.event("walking", Position=100), Duration=2, Seed=1);
%     r = dasim.comparePath(dasim.detect(dasim.process(rec)), rec.truth(1));  disp(r.DistanceToPath)
%
%   LIMITS. detect gives one position for the whole recording: for a moving event it is a point of the path, not a position at a time.
%
%   See also dasim.detect, dasim.evaluate.

arguments
    hit
    truth
end
if ~(isstruct(hit) && isscalar(hit) && isfield(hit, 'position'))
    error('dasim:comparePath:badInput', 'First input must be the result of dasim.detect (a struct with the field position). Run  hit = dasim.detect(out)  first.');
end
if ~(isstruct(truth) && isscalar(truth) && all(isfield(truth, {'Width', 'Path', 'OnFiber', 'dL', 'Position'})))
    error('dasim:comparePath:badInput', 'Second input must be one entry of rec.truth from dasim.simulate, for example  dasim.comparePath(hit, rec.truth(1)).');
end
w = truth.Width / 2;
p = truth.Path(truth.OnFiber);
if isempty(p), p = truth.Path; end
r.HitPosition = hit.position;
r.PathRange = [min(p) max(p)];
r.InsidePathRange = hit.position >= r.PathRange(1) - w && hit.position <= r.PathRange(2) + w;
r.DistanceToPath = max([r.PathRange(1) - hit.position, hit.position - r.PathRange(2), 0]);
e = abs(truth.dL(truth.OnFiber)).^2;
if isempty(e) || sum(e) == 0, e = ones(size(p)); end
r.MeanPath = sum(p(:) .* e(:)) / sum(e);
r.DistanceToMeanPath = abs(hit.position - r.MeanPath);
r.DistanceToPosition = abs(hit.position - truth.Position);
end
