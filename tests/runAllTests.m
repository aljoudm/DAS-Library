function results = runAllTests(opts)
%RUNALLTESTS  Run the tests of the toolbox in this MATLAB session.
%   results = runAllTests()                    fast tests only (about 1 minute)
%   results = runAllTests(IncludeSlow=true)    also the slow tests in tests/slow (several minutes)
%   Errors if any test fails. From a shell:  matlab -batch "cd tests; runAllTests(IncludeSlow=true)"
arguments
    opts.IncludeSlow (1,1) logical = false
end
here = fileparts(mfilename('fullpath'));
suite = matlab.unittest.TestSuite.fromFolder(here);
if opts.IncludeSlow
    suite = [suite, matlab.unittest.TestSuite.fromFolder(fullfile(here, 'slow'))];
end
runner = matlab.unittest.TestRunner.withTextOutput('OutputDetail', matlab.unittest.Verbosity.Detailed);
results = runner.run(suite);
% a test that errors is Failed and Incomplete; a test filtered by an assumption (for example: a toolbox is not installed here) is only Incomplete and is not a failure
if any([results.Failed])
    error('runAllTests:failed', '%d test(s) failed.', nnz([results.Failed]));
end
fprintf('\nAll %d tests passed (%d filtered by an assumption).\n', nnz([results.Passed]), nnz([results.Incomplete]));
end
