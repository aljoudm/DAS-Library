function prof = loadProfile(profile)
%LOADPROFILE  Read and check a device profile (JSON).
%   prof = dasim.internal.loadProfile("generic")        profile in the library's profiles folder
%   prof = dasim.internal.loadProfile("path/my.json")   any profile file
%
%   prof.name, prof.value.<Key>, prof.tag.<Key>, prof.unit.<Key>, prof.note.<Key>.
%   Checks: no unknown or missing key, one member of each OR pair, every value has a valid tag.

profile = string(profile);
if endsWith(profile, ".json", "IgnoreCase", true) || contains(profile, "/") || contains(profile, "\")
    file = profile;
else
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    file = fullfile(root, "profiles", profile + ".json");
end
if ~isfile(file)
    error('dasim:device:unknownProfile', ...
        'Profile "%s" not found (looked for %s). Use "generic" or the path of a .json profile.', profile, file);
end

try
    raw = jsondecode(fileread(file));
catch err
    error('dasim:device:badProfile', 'Profile file %s is not valid JSON: %s', file, err.message);
end
if ~isfield(raw, 'parameters') || ~isstruct(raw.parameters)
    error('dasim:device:badProfile', 'Profile %s has no "parameters" block.', file);
end

keys = dasim.internal.profileKeys();
given = fieldnames(raw.parameters);
unknown = setdiff(given, keys);
if ~isempty(unknown)
    error('dasim:device:badProfile', 'Profile %s has unknown key(s): %s.', file, strjoin(unknown, ', '));
end
missing = setdiff(keys, given);
if ~isempty(missing)
    error('dasim:device:badProfile', 'Profile %s lacks key(s): %s.', file, strjoin(missing, ', '));
end

prof.name = string(raw.name);
% wavelength at which GroupIndex and BackscatterCoefficient hold (optional; empty = not stated)
prof.referenceWavelength = [];
if isfield(raw, 'referenceWavelength') && isnumeric(raw.referenceWavelength)
    prof.referenceWavelength = raw.referenceWavelength;
end
prof.value = struct();  prof.tag = struct();  prof.unit = struct();  prof.note = struct();
for i = 1:numel(keys)
    k = keys{i};  e = raw.parameters.(k);
    prof.value.(k) = e.value;
    prof.tag.(k)   = string(e.tag);
    prof.unit.(k)  = string(e.unit);
    prof.note.(k)  = string(e.note);
end

% pairs and optional keys
optional = {'NoisePower', 'SNR'};
pairs = {{'PulseWidth', 'Resolution'}, {'SamplingRate', 'ChannelSpacing'}};
paired = [pairs{1}, pairs{2}];
for i = 1:numel(pairs)
    a = pairs{i}{1};  b = pairs{i}{2};
    na = ~isempty(prof.value.(a));  nb = ~isempty(prof.value.(b));
    if na && nb
        error('dasim:device:orPair', 'Profile %s gives both %s and %s: give only one.', file, a, b);
    elseif ~na && ~nb
        error('dasim:device:profileNotFilled', 'Profile %s gives neither %s nor %s: fill in one of them.', file, a, b);
    end
end
if ~isempty(prof.value.NoisePower) && ~isempty(prof.value.SNR)
    error('dasim:device:orPair', 'Profile %s gives both NoisePower and SNR: give only one.', file);
end
for i = 1:numel(keys)
    k = keys{i};
    if isempty(prof.value.(k))
        if any(strcmp(k, [optional, paired])), continue; end
        error('dasim:device:profileNotFilled', 'Profile %s: "%s" is not filled in.', file, k);
    end
    if ~(ischar(prof.value.(k)) || (isnumeric(prof.value.(k)) && isscalar(prof.value.(k)) && isfinite(prof.value.(k))))
        error('dasim:device:badProfile', 'Profile %s: "%s" must be one finite number (or text for PulseShape).', file, k);
    end
    if isempty(regexp(prof.tag.(k), '^\[(TYPICAL: .+|ASSUMED|SIM SETTING)\]$', 'once'))
        error('dasim:device:badTag', ...
            'Profile %s: "%s" needs a tag [TYPICAL: source], [ASSUMED] or [SIM SETTING] (found "%s").', ...
            file, k, prof.tag.(k));
    end
end
end
