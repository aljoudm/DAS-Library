function T = brnoEvents(root, opts)
%BRNOEVENTS  Annotated events (curves) of the public Brno DAS dataset, from the label files and h5 sizes only.
%   T = brnoEvents(root)     root = folder that holds extract/ (labels) and raw/ (h5), see validation/README.md
%
%   Dataset: Tomasov et al. 2025, Sci Data, doi 10.1038/s41597-025-05088-4; data doi 10.6084/m9.figshare.27004732 (CC BY).
%   One event = one annotated curve (x = channel, 0-based; y = bitmap row, 0-based). Here channels are 1-based (MATLAB).
%   Columns: recording, folder, class (label folder), role, curve, xmin, xmax, ymin, ymax, spr (samples per row),
%   nt, nch, fs, spacing, h5, traj (channel of the curve for every row ymin..ymax, 1-based).
%   Role: "locked" = recordings kept out of tuning (chosen before this study in another project, config/splits.json of
%   full-das: walking_2023-04-17T121933, fence_2023-04-17T123117, auto4_2023-06-06T144655); "dev" = the others.
arguments
    root (1,1) string
    opts.AllFolders (1,1) logical = false     % true: also the folders longboard, manipulation, openclose, regular (classes of the same names)
end
labDir = fullfile(root, 'extract', 'DAS-dataset', 'data');
rawDir = fullfile(root, 'raw', 'DAS-dataset', 'data');
folders = ["walk" "running" "car" "fence" "construction"];
classes = ["walking" "running" "vehicle" "fence" "construction"];
if opts.AllFolders
    folders = [folders "longboard" "manipulation" "openclose" "regular"];  classes = [classes "longboard" "manipulation" "openclose" "regular"];
end
locked = ["walking_2023-04-17T121933+0100" "fence_2023-04-17T123117+0100" "auto4_2023-06-06T144655+0100"];
rows = {};
for fi = 1:numel(folders)
    files = dir(fullfile(labDir, folders(fi), '*.json'));
    for k = 1:numel(files)
        name = erase(string(files(k).name), ".json");
        j = jsondecode(fileread(fullfile(files(k).folder, files(k).name)));
        h5 = fullfile(rawDir, folders(fi), name + ".h5");
        if ~isfile(h5)
            error('brnoEvents:noRaw', 'Raw file %s is missing.', h5);
        end
        sz = h5info(h5, '/Acquisition/Raw[0]/RawData').Dataspace.Size;       % [channels time]
        nch = sz(1);  nt = sz(2);
        R = j.shape(1);  spr = floor(nt / R);
        fs = h5readatt(h5, '/Acquisition/Raw[0]', 'OutputDataRate');
        spacing = h5readatt(h5, '/Acquisition', 'SpatialSamplingInterval');
        cn = string(fieldnames(j));  cn = cn(startsWith(cn, "curve"));
        [~, ord] = sort(double(extractAfter(cn, "curve")));  cn = cn(ord);
        role = "dev";  if ismember(name, locked), role = "locked"; end
        for c = 1:numel(cn)
            x = j.(cn(c)).x(:);  y = j.(cn(c)).y(:);
            r0 = floor(min(y));  r1 = ceil(max(y));
            rr = (r0:r1)';  tr = nan(size(rr));
            for q = 1:numel(rr)
                m = y >= rr(q) - 0.5 & y < rr(q) + 0.5;
                if any(m), tr(q) = mean(x(m)); end
            end
            good = ~isnan(tr);
            if nnz(good) < 2, tr = repmat(mean(x), size(rr)) + 1; else, tr = interp1(rr(good), tr(good), rr, 'linear', 'extrap') + 1; end      % 1-based channel
            rows(end+1, :) = {name, folders(fi), classes(fi), role, c-1, floor(min(x))+1, ceil(max(x))+1, r0, r1, spr, nt, nch, fs, spacing, h5, {tr}}; %#ok<AGROW>
        end
    end
end
T = cell2table(rows, 'VariableNames', {'recording','folder','class','role','curve','xmin','xmax','ymin','ymax','spr','nt','nch','fs','spacing','h5','traj'});
T.recording = string(T.recording);  T.folder = string(T.folder);  T.class = string(T.class);  T.role = string(T.role);  T.h5 = string(T.h5);
end
