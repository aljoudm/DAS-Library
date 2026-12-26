function tests = test_dascore
%TEST_DASCORE  dasim.exportDASCore writes the layout that DASCore opens (datasets /data /time /distance, attribute dims). The Python check with DASCore itself is tests/python/check_dascore.py (run in GitHub Actions and by buildtool dascore).
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.oldPath = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox'));
tc.TestData.out = dasim.process(dasim.simulate(dasim.device("generic", FiberLength=100, PulseRate=1000), dasim.event("walking", Position=50), Duration=1, Seed=1));
end

function teardownOnce(tc)
path(tc.TestData.oldPath);
end

function testLayout(tc)
f = [tempname '.h5'];  cleanup = onCleanup(@() delete(f));
info = dasim.exportDASCore(tc.TestData.out, f);
tc.verifyEqual(string(h5readatt(f, '/', 'dims')), "time,distance");
d = h5info(f);  names = string({d.Datasets.Name});
tc.verifyTrue(all(ismember(["data" "time" "distance"], names)));
tc.verifyEqual(h5read(f, '/data'), double(tc.TestData.out.dL));              % MATLAB channels x time = Python time x channels
tc.verifyEqual(h5read(f, '/time'), double(tc.TestData.out.t(:)));
tc.verifyEqual(h5read(f, '/distance'), double(tc.TestData.out.z(:)));
tc.verifyEqual(info.Size, [size(tc.TestData.out.dL, 2) size(tc.TestData.out.dL, 1)]);
tc.verifyEqual(string(h5readatt(f, '/', 'toolbox_version')), dasim.version());
end

function testStartTimeAndOverwrite(tc)
f = [tempname '.h5'];  cleanup = onCleanup(@() delete(f));
dasim.exportDASCore(tc.TestData.out, f, StartTime=datetime(2024, 5, 1, 12, 0, 0, TimeZone="UTC"));
t = h5read(f, '/time');
tc.verifyEqual(t(1), posixtime(datetime(2024, 5, 1, 12, 0, 0, TimeZone="UTC")));
tc.verifyError(@() dasim.exportDASCore(tc.TestData.out, f), 'dasim:exportDASCore:exists');
dasim.exportDASCore(tc.TestData.out, f, Overwrite=true);
end

function testErrors(tc)
tc.verifyError(@() dasim.exportDASCore(struct('a', 1), [tempname '.h5']), 'dasim:exportDASCore:badInput');
o = tc.TestData.out;  o.dL(3, 3) = NaN;
tc.verifyError(@() dasim.exportDASCore(o, [tempname '.h5']), 'dasim:exportDASCore:nonFinite');
end
