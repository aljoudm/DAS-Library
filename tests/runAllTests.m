function results = runAllTests(opts)
%RUNALLTESTS  Run the tests of the library in this MATLAB session.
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
if any([results.Failed]) || any([results.Incomplete])
    error('runAllTests:failed', '%d test(s) failed, %d incomplete.', nnz([results.Failed]), nnz([results.Incomplete]));
end
fprintf('\nAll %d tests passed.\n', numel(results));
end
