function R = adSaveChecks(R, s, dev, rec, out, ev, dur, seed)
%ADSAVECHECKS  DASCore export and read-back; own formats: MAT file with reproduce, labelled data set (HDF5) written twice.
tmp = tempname;  mkdir(tmp);  cleaner = onCleanup(@() rmdir(tmp, 's'));
% DASCore export
try
    f = fullfile(tmp, "e.h5");
    dasim.exportDASCore(out, f);
    d = h5read(f, '/data');  t = h5read(f, '/time');  z = h5read(f, '/distance');  dims = h5readatt(f, '/', 'dims');
    ok = isequal(size(d), size(out.dL)) && max(abs(double(d(:)) - double(out.dL(:)))) == 0 && max(abs(t(:) - out.t(:))) < 1e-12 && max(abs(z(:) - out.z(:))) < 1e-9 && string(dims) == "time,distance";
    R.cDascore = double(ok);
catch e
    R.cDascore = 0;  R.Fail = strtrim(R.Fail + " export: " + string(e.identifier) + " " + string(e.message));
end
% own format 1: MAT file and reproduce
ok1 = true;
try
    if numel(rec.field) <= 5e6
        f = fullfile(tmp, "r.mat");  save(f, 'rec', '-v7.3');  q = load(f);
        ok1 = isequal(q.rec.field, rec.field) && isequal(q.rec.truth(1).Position, rec.truth(1).Position);
        rr = dasim.reproduce(rec);
        ok1 = ok1 && isequal(rr.field, rec.field);
    end
catch e
    ok1 = false;  R.Fail = strtrim(R.Fail + " mat/reproduce: " + string(e.identifier) + " " + string(e.message));
end
% own format 2: labelled data set, written twice with the same seed
ok2 = true;
try
    Lw = min(dev.FiberLength, max(300, 6 * (dev.GaugeLength + dev.Resolution)));
    sw = s;  sw.FiberLength = Lw;
    dw = adMakeDev(sw);
    mg = min(40, 0.3 * Lw);
    f1 = fullfile(tmp, "a.h5");  f2 = fullfile(tmp, "b.h5");
    dasim.makeDataset(dw, f1, WindowsPerClass=3, Duration=min(dur, 1), Seed=seed, Margin=mg, Classes=["walking" "rest"]);
    dasim.makeDataset(dw, f2, WindowsPerClass=3, Duration=min(dur, 1), Seed=seed, Margin=mg, Classes=["walking" "rest"]);
    A = dasim.readDataset(f1);  B = dasim.readDataset(f2);
    ok2 = isequaln(A.dL, B.dL) && isequaln(A.z, B.z) && isequaln(A.t, B.t) && size(A.dL, 1) == 6 && size(A.dL, 3) == numel(A.z) && size(A.dL, 2) == numel(A.t) ...
          && all(isfinite(A.dL(:))) && isequaln(A.labels, B.labels) && abs(A.fs - 1 / (A.t(2) - A.t(1))) < 1e-6 * A.fs;
catch e
    ok2 = false;  R.Fail = strtrim(R.Fail + " dataset: " + string(e.identifier) + " " + string(e.message));
end
R.cSave = double(ok1 && ok2);
end
