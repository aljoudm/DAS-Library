function C = crossSetup2(root, opts)
%CROSSSETUP2  Layout of the corrected cross-recording study (CROSS_BASELINE_RULES2.md): roles, tiles, labels and mirror copies of labels, quiet masks. Labels only
%   (the hidden-activity masks come from hiddenActivity, run before).
%   C.rec    recordings: name, day, stamp, role2 ("dev" | "seen" | "final"), S0 (mirror sum of the day), nch, spr, wr, nP, spacing, h5
%   C.tiles  one row per tile (300 channels, start every 100 channels): kind ("event" | "quiet" | "excluded"), hiddenShare = share of active channels; kind "quiet" here is the tolerant
%            definition (label-free and hiddenShare <= 0.20); the primary one is quiet AND hiddenShare <= 0.05 (CROSS_BASELINE_RULES2.md section 4)
%   C.busy   cell per recording: logical [nch x nP], label or mirror copy of a label within 100 channels and +-1 s
arguments
    root (1,1) string
    opts.Hidden (1,1) logical = true
end
C0 = crossSetup(root);  R = C0.rec;  A = brnoEvents(root, AllFolders=true);
dev = ["walking2" "running" "auto" "auto2" "auto4_2023-06-06T145055" "kopani_plot" "plot" "reconstruction1"];
seen = ["walking_2023" "fence" "auto4_2023-06-06T144655"];
nR = height(R);  role2 = strings(nR, 1);  S0 = zeros(nR, 1);
for q = 1:nR
    n = R.name(q);
    if startsWith(n, "walking2") || startsWith(n, "running") || startsWith(n, "auto_") || startsWith(n, "auto2") || contains(n, "auto4_2023-06-06T145055") || startsWith(n, "kopani_plot") || startsWith(n, "plot_") || startsWith(n, "reconstruction1")
        role2(q) = "dev";
    elseif startsWith(n, "walking_2023") || startsWith(n, "fence") || contains(n, "auto4_2023-06-06T144655")
        role2(q) = "seen";
    else
        role2(q) = "final";
    end
    S0(q) = 1632;  if R.day(q) == "2023-06-06", S0(q) = 1630; end
end
R.role2 = role2;  R.S0 = S0;
busy = cell(nR, 1);  rows = {};  c0s = cell(nR, 1);
H = [];  if opts.Hidden && isfile(fullfile(tempdir, 'cross_baseline2', 'hidden_masks.mat')), H = load(fullfile(tempdir, 'cross_baseline2', 'hidden_masks.mat')); end
for q = 1:nR
    Ar = A(A.recording == R.name(q), :);  g = ceil(20000 / R.spr(q));  nch = R.nch(q);
    B = false(nch, R.nP(q));  Dm = B;  Dd = B;
    for p = 1:R.nP(q)
        a = (p - 1) * R.wr(q);  b = a + R.wr(q) - 1;
        for j = find(Ar.ymax >= a - g & Ar.ymin <= b + g).'
            B(max(1, Ar.xmin(j) - 100):min(nch, Ar.xmax(j) + 100), p) = true;
            lo = max(1, R.S0(q) - Ar.xmax(j) - 100);  hi = min(nch, R.S0(q) - Ar.xmin(j) + 100);  if lo <= hi, B(lo:hi, p) = true; end
        end
        % events exactly overlapping the piece rows (no guard): direct and mirror
        for j = find(Ar.ymax >= a & Ar.ymin <= b).'
            Dd(max(1, Ar.xmin(j)):min(nch, Ar.xmax(j)), p) = true;
            lo = max(1, R.S0(q) - Ar.xmax(j));  hi = min(nch, R.S0(q) - Ar.xmin(j));  if lo <= hi, Dm(lo:hi, p) = true; end
        end
    end
    hid = false(nch, R.nP(q));
    if ~isempty(H) && isfield(H, 'hidMask'), hid = H.hidMask{q}; end
    busy{q} = B;
    cs = 1:100:(nch - 299);  if cs(end) < nch - 299, cs(end+1) = nch - 299; end
    c0s{q} = cs;
    for p = 1:R.nP(q)
        edge = p == 1 || p == R.nP(q);
        for c0 = cs
            ch = c0:(c0 + 299);
            ev = any(Dd(ch, p));  evm = any(Dm(ch, p));
            if ev || evm, kind = "event";
            elseif edge || any(B(ch, p)) || mean(hid(ch, p)) > 0.20, kind = "excluded";
            else, kind = "quiet"; end
            rows(end+1, :) = {q, p, c0, kind, edge, ev, evm, mean(hid(ch, p)), any(B(ch, p))}; %#ok<AGROW>
        end
    end
end
T = cell2table(rows, 'VariableNames', {'rec','piece','c0','kind','edge','direct','mirror','hiddenShare','labelBusy'});  T.kind = string(T.kind);
C.rec = R;  C.tiles = T;  C.busy = busy;  C.old = C0;
end
