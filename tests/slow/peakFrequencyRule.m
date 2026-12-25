function R = peakFrequencyRule(Variation, opts)
%PEAKFREQUENCYRULE  How well does the peak frequency alone separate the six intrusion classes? (data check)
%   R = peakFrequencyRule(false)    fixed waveform parameters (before)
%   R = peakFrequencyRule(true)     natural variation (after)
%   Builds a data set (WindowsPerClass=60, 6 intrusion classes, 300 m windows), finds for every window the channel
%   with the largest 8-200 Hz energy and its peak frequency in 8-200 Hz (FFT of that channel), learns the
%   MEDIAN peak frequency of each class on the training windows, and labels every validation + test window with the
%   class whose median is nearest. R.accuracy: fraction correct on validation + test. Chance level: 1/6.
%   This is a check of the data, not a classifier. R.medians, R.iqr per class, R.confusion.
arguments
    Variation (1,1) logical
    opts.WindowsPerClass (1,1) double = 60
    opts.Seed (1,1) double = 4242
end
cls = ["walking" "running" "digging" "climbing" "vehicle" "animal"];
dev = dasim.device("generic", FiberLength=300, PulseRate=2000);
f = fullfile(tempname, 'rule.h5');
dasim.makeDataset(dev, f, WindowsPerClass=opts.WindowsPerClass, Classes=cls, Seed=opts.Seed, Variation=Variation, Moving=false);       % the study of version 0.1: sources stay in place
D = dasim.readDataset(f);
n = size(D.dL, 1);  pk = zeros(n, 1);
fs = D.fs;  nT = size(D.dL, 2);
fr = (0:nT-1) * fs / nT;  band = fr >= 8 & fr <= 200;
for i = 1:n
    X = squeeze(D.dL(i, :, :));                       % time x channel
    h = dasim.detect(struct('dL', X.', 'z', D.z(:).', 'fs', fs));
    P = abs(fft(double(X(:, h.channel)))).^2;
    P(~band) = 0;
    [~, k] = max(P(1:floor(nT/2)));
    pk(i) = fr(k);
end
L = D.labels;
train = L.split == "train";  held = ~train;
med = zeros(1, numel(cls));  q = zeros(2, numel(cls));
for c = 1:numel(cls)
    v = pk(train & L.class == cls(c));
    med(c) = median(v);  q(:, c) = [prctile_(v, 25); prctile_(v, 75)];
end
[~, pred] = min(abs(pk - med), [], 2);
[~, truth] = ismember(L.class, cls);
conf = zeros(numel(cls));
for i = find(held).'
    conf(truth(i), pred(i)) = conf(truth(i), pred(i)) + 1;
end
R.accuracy = trace(conf) / sum(conf(:));
R.classes = cls;  R.medians = med;  R.q25 = q(1, :);  R.q75 = q(2, :);  R.confusion = conf;
R.peak = pk;  R.labels = L;  R.nHeld = nnz(held);
end

function v = prctile_(x, p)
% percentile by interpolation, base MATLAB
x = sort(x(:));  n = numel(x);
r = 1 + (n - 1) * p / 100;  lo = floor(r);  hi = ceil(r);
v = x(lo) + (r - lo) * (x(hi) - x(lo));
end
