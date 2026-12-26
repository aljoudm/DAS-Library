function res = evaluate(detector, recordings, labels, opts)
%DASIM.EVALUATE  How well does a detector find labelled events? Same function for simulated and for real recordings, for the built-in detectors and for your own.
%
%   res = dasim.evaluate(detector, recordings, labels)
%   res = dasim.evaluate(@(out) myDetector(out), recordings, labels, FalseAlarmRate=0.05, Tolerance=10)
%   res = dasim.evaluate("blocks", recs, labels, CheckQuiet=moreQuietRecs)
%
%   Inputs
%     detector    a function handle  hit = f(out)  that returns a struct with the fields  score  (larger = more likely an event) and  position  (metres along the
%                 fibre, the same axis as out.z); or the name of a built-in detector: "mean" (dasim.detect on the whole recording), "blocks" (0.5 s blocks, Pool max),
%                 "ratio" (Evidence="ratio", 0.5 s blocks, Persist=5, Band 2-200 Hz). Built-ins go through exactly the same code as your own handle.
%     recordings  cell array (1 x N) of recordings: output of dasim.process or dasim.importRecording (fields dL, z, fs).
%     labels      cell array (1 x N), one entry per recording:  []  a quiet recording (no event);  a number p  an event at position p [m];  [a b]  an event whose path
%                 runs from a to b [m];  or one entry of rec.truth from dasim.simulate (its Path is used).
%   Name-value options
%     FalseAlarmRate  (0.05)  share of quiet recordings that may raise an alarm; sets the threshold as the ceil((n+1)*(1-FalseAlarmRate))-th smallest score of the
%                             n quiet recordings.  Needs n >= ceil(1/FalseAlarmRate) - 1 quiet recordings (19 for 5 %), else an error tells you how many.
%     Tolerance       (10)    a detected position counts as right if it is within this distance [m] of the path.
%     Threshold       ([])    use this threshold instead of the quiet recordings (then no quiet recordings are needed).
%     CheckQuiet      ({})    further quiet recordings that were NOT used for the threshold; the false alarms are counted on them (res.FalseAlarms).
%     EdgeChannels    (8)     channels at each end that are not counted for the chance level (as dasim.detect).
%     Seed            (1)     seed of the bootstrap for the AUC interval (does not touch the global random stream).
%
%   Outputs (struct res)
%     Threshold            alarm threshold used
%     DetectionRate        [rate low high]   events with score above the threshold, 95 % Wilson interval
%     FoundRate            [rate low high]   events detected AND within Tolerance of the path ("found")
%     PositionRate         [rate low high]   events whose maximum is within Tolerance of the path, whatever the score
%     ChanceLevel          mean over the events of the share of allowed channels within Tolerance of the path: the PositionRate a random guess would get
%     PositionError        [median q25 q75]  of detected events, distance to the path [m]
%     FalseAlarms          [count n rate low high]  on CheckQuiet (NaN if none given);  FalseAlarmsPerHour  rate * 3600 / duration of one recording
%     AUC                  [auc low high]    event scores against quiet scores, bootstrap over recordings
%     Table                one row per recording: label, score, position, distance, detected, near
%
%   Example
%     dev = dasim.device("generic", FiberLength=300, PulseRate=1000, GaugeLength=10, Resolution=10, ChannelSpacing=2, PeakPower=0.1);
%     recs = cell(1, 60);  labels = cell(1, 60);
%     for i = 1:60
%         if mod(i, 3) == 0, ev = dasim.event("walking", Position=100 + 3*i);  else, ev = [];  end
%         rec = dasim.simulate(dev, ev, Duration=4, Seed=10*i);  recs{i} = dasim.process(rec);
%         if ~isempty(ev), labels{i} = rec.truth(1);  end
%     end
%     res = dasim.evaluate("mean", recs, labels);  disp(res.FoundRate)
%
%   LIMITS. One decision per recording: the maximum over the cable. The quiet recordings must really be quiet (check with dasim.checkQuiet); the threshold is only as good as
%   they are. Events in the same recording are not separated: label the recording with the one event you want found. The intervals assume independent recordings.
%
%   See also dasim.detect, dasim.checkQuiet, dasim.comparePath, dasim.calibrateThreshold.

arguments
    detector
    recordings (1,:) cell
    labels (1,:) cell
    opts.FalseAlarmRate (1,1) double {mustBeGreaterThan(opts.FalseAlarmRate, 0), mustBeLessThan(opts.FalseAlarmRate, 0.5)} = 0.05
    opts.Tolerance (1,1) double {mustBePositive} = 10
    opts.Threshold double = []
    opts.CheckQuiet (1,:) cell = {}
    opts.EdgeChannels (1,1) double {mustBeNonnegative, mustBeInteger} = 8
    opts.Seed (1,1) double = 1
end
f = resolveDetector(detector);
n = numel(recordings);
if numel(labels) ~= n
    error('dasim:evaluate:labelCount', 'labels has %d entries but there are %d recordings. Give one label per recording: [] for a quiet recording, a position [m] or [from to] for an event.', numel(labels), n);
end
if n == 0, error('dasim:evaluate:noRecordings', 'No recordings given. Pass a cell array of outputs of dasim.process or dasim.importRecording.'); end
rng0 = [];  %#ok<NASGU>
score = nan(n, 1);  pos = nan(n, 1);  rangeLab = nan(n, 2);  isEv = false(n, 1);
for i = 1:n
    o = recordings{i};
    if ~(isstruct(o) && all(isfield(o, {'dL', 'z', 'fs'})))
        error('dasim:evaluate:badRecording', 'Recording %d is not a recording. Use the output of dasim.process or dasim.importRecording (a struct with dL, z and fs).', i);
    end
    h = f(o);
    if ~(isstruct(h) && isfield(h, 'score') && isfield(h, 'position') && isscalar(h.score) && isscalar(h.position))
        error('dasim:evaluate:badDetector', 'The detector must return a struct with the scalar fields score and position (position in metres along the fibre). It returned something else for recording %d.', i);
    end
    score(i) = h.score;  pos(i) = h.position;
    L = labelRange(labels{i}, i);
    if ~isempty(L), isEv(i) = true;  rangeLab(i, :) = L; end
end
if ~any(isEv), error('dasim:evaluate:noEvents', 'No recording has a label. Give at least one event: labels{i} = position [m] or [from to].'); end
q = find(~isEv);
if isempty(opts.Threshold)
    nq = numel(q);  need = ceil(1 / opts.FalseAlarmRate) - 1;
    if nq < need
        error('dasim:evaluate:tooFewQuiet', ['%d quiet recordings are too few for a false-alarm rate of %g: at least %d are needed (labels{i} = []). ' ...
            'Add quiet recordings, raise FalseAlarmRate, or give Threshold=...'], nq, opts.FalseAlarmRate, need);
    end
    srt = sort(score(q));  thr = srt(min(nq, ceil((nq + 1) * (1 - opts.FalseAlarmRate))));
else
    thr = opts.Threshold;
    if ~isscalar(thr) || ~(thr > 0), error('dasim:evaluate:badThreshold', 'Threshold must be one positive number (a score; scores are positive). Leave Threshold out to take it from the quiet recordings.'); end
end
ev = find(isEv);
dist = zeros(numel(ev), 1);  chance = zeros(numel(ev), 1);
for j = 1:numel(ev)
    i = ev(j);  r = rangeLab(i, :);
    dist(j) = max([r(1) - pos(i), pos(i) - r(2), 0]);
    z = recordings{i}.z(:);  ok = z((opts.EdgeChannels + 1):(numel(z) - opts.EdgeChannels));
    chance(j) = mean(max(max(r(1) - ok, ok - r(2)), 0) <= opts.Tolerance);
end
det = score(ev) > thr;  near = dist <= opts.Tolerance;  found = det & near;
res.Version = dasim.version();  res.Options = opts;       % version and all options are stored
res.Threshold = thr;
res.DetectionRate = wl(sum(det), numel(ev));
res.FoundRate = wl(sum(found), numel(ev));
res.PositionRate = wl(sum(near), numel(ev));
res.ChanceLevel = mean(chance);
d = dist(det);  if isempty(d), res.PositionError = [NaN NaN NaN]; else, res.PositionError = [median(d) quantile(d, 0.25) quantile(d, 0.75)]; end
res.FalseAlarms = [NaN NaN NaN NaN NaN];  res.FalseAlarmsPerHour = NaN;
if ~isempty(opts.CheckQuiet)
    sc = zeros(1, numel(opts.CheckQuiet));
    for i = 1:numel(opts.CheckQuiet), sc(i) = f(opts.CheckQuiet{i}).score; end
    k = sum(sc > thr);  w = wl(k, numel(sc));
    res.FalseAlarms = [k numel(sc) w];
    dur = size(recordings{1}.dL, 2) / recordings{1}.fs;  res.FalseAlarmsPerHour = w(1) * 3600 / dur;
end
res.AUC = aucBoot(score(ev), score(q), ev, q, opts.Seed);
res.Table = table((1:n).', isEv, score, pos, nan(n, 1), false(n, 1), false(n, 1), 'VariableNames', {'Recording', 'Event', 'Score', 'Position', 'Distance', 'Detected', 'Near'});
res.Table.Distance(ev) = dist;  res.Table.Detected = score > thr;  res.Table.Near(ev) = near;
end

function f = resolveDetector(d)
if isa(d, 'function_handle'), f = d; return, end
if ~(isstring(d) || ischar(d))
    error('dasim:evaluate:badDetector', 'detector must be a function handle  hit = f(out)  or one of the names "mean", "blocks", "ratio".');
end
switch string(d)
    case "mean",   f = @(o) dasim.detect(o);
    case "blocks", f = @(o) dasim.detect(o, BlockSeconds=0.5, Pool="max");
    case "ratio",  f = @(o) dasim.detect(o, BlockSeconds=0.5, Evidence="ratio", Persist=5, Band=[2 min(200, 0.4 * o.fs)]);
    otherwise
        error('dasim:evaluate:unknownDetector', 'Unknown built-in detector "%s". Use "mean", "blocks" or "ratio", or pass a function handle.', string(d));
end
end

function r = labelRange(L, i)
r = [];
if isempty(L), return, end
if isstruct(L)
    if ~all(isfield(L, {'Path', 'OnFiber'})), error('dasim:evaluate:badLabel', 'Label %d is a struct without Path and OnFiber. Use rec.truth(1) from dasim.simulate, a position [m] or [from to].', i); end
    p = L.Path(L.OnFiber);  if isempty(p), p = L.Path; end
    r = [min(p) max(p)];  if isfield(L, 'Width'), r = r + [-1 1] * L.Width / 2; end
elseif isnumeric(L) && isscalar(L) && isfinite(L), r = [L L];
elseif isnumeric(L) && numel(L) == 2 && all(isfinite(L)), r = [min(L) max(L)];
else
    error('dasim:evaluate:badLabel', 'Label %d must be [] (quiet), a position [m], [from to] [m], or one entry of rec.truth.', i);
end
end

function ci = wl(k, n)
w = dasim.internal.wilson(k, n);  ci = [k / n w];
end

function a = aucBoot(x, y, ie, iq, seed)
if isempty(x) || isempty(y), a = [NaN NaN NaN]; return, end
a0 = mw(x, y);  rs = RandStream('mt19937ar', 'Seed', seed);  B = zeros(300, 1);
for b = 1:300
    xs = x(randi(rs, numel(x), numel(x), 1));  ys = y(randi(rs, numel(y), numel(y), 1));  B(b) = mw(xs, ys);
end
a = [a0 quantile(B, 0.025) quantile(B, 0.975)];
end

function a = mw(x, y)
a = mean(mean(x(:) > y(:).')) + 0.5 * mean(mean(x(:) == y(:).'));
end
