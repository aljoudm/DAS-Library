function R = checkLowBand(root)
%CHECKLOWBAND  Is the true spectral peak of real walking below 8 Hz? (report only; nothing is changed)
%   R = checkLowBand(root)   walking events of the Brno dataset, same channel and passage as realFeatureTable, band 2-200 Hz instead of 8-200 Hz.
%   Per event: peak frequency in 2-200 Hz, the share of the energy below 8 Hz, 8-20 Hz and above 20 Hz, and the ratio
%   event channel / reference channel 50 m away (absolute power, the central part of the event rows, same length) in the bands 2-8, 8-20 and 20-60 Hz. A ratio near 1 means that band is also present away from the event (drift, noise), not specific to it. The reference may contain other sources.
T = brnoEvents(root);  T = T(T.class == "walking", :);
rows = cell(height(T), 1);
for i = 1:height(T)
    ev = T(i, :);
    F = realEventFeatures(ev, false, [2 200]);
    % reference: a channel 50 m away along the fibre during the SAME rows (every recording is busy at all times, so no quiet time exists)
    ref = F.cstar + 50;  if ref > ev.nch, ref = F.cstar - 50; end
    rowsP = max(0, ev.ymin - 5);  Xr = brnoSlab(ev.h5, [F.cstar ref], rowsP, min(floor(ev.nt / ev.spr) - 1, ev.ymax + 5), ev.spr, ev.nt, 40);
    n0 = round((ev.ymin - rowsP) * ev.spr / 40);                 % the passage is not located again: use the central part of the same length
    mid0 = round(size(Xr, 2) / 2);  n = round(F.passageLen * 500);  a = max(1, mid0 - round(n/2));  b = min(size(Xr, 2), a + n - 1);
    Pev = signalFeatures(double(Xr(1, a:b)), 500, false, [2 200]);
    Pq  = signalFeatures(double(Xr(2, a:b)), 500, false, [2 200]);
    ratio = nan(1, 3);  bands = [2 8; 8 20; 20 60];
    for k = 1:3
        m = Pev.fg >= bands(k, 1) & Pev.fg < bands(k, 2);
        ratio(k) = sum(Pev.psdAbs(m)) / sum(Pq.psdAbs(m));
    end
    lo = sum(F.psd(F.fg < 8));  mid = sum(F.psd(F.fg >= 8 & F.fg < 20));  hi = sum(F.psd(F.fg >= 20));
    rows{i} = {ev.recording, ev.role, ev.curve, F.peakHz, lo, mid, hi, ratio(1), ratio(2), ratio(3)};
end
R = cell2table(vertcat(rows{:}), 'VariableNames', {'recording','role','curve','peakHz','shareBelow8','share8to20','shareAbove20','ratio2to8','ratio8to20','ratio20to60'});
R.recording = string(R.recording);  R.role = string(R.role);
end
