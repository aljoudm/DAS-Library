function results = runAllTests()
%RUNALLTESTS  Run every test of the library in this MATLAB session.
%   results = runAllTests()      prints the result of each test and errors if any test fails.
%   From a shell:  matlab -batch "cd tests; runAllTests"
here = fileparts(mfilename('fullpath'));
suite = matlab.unittest.TestSuite.fromFolder(here);
runner = matlab.unittest.TestRunner.withTextOutput('OutputDetail', matlab.unittest.Verbosity.Detailed);
results = runner.run(suite);
if any([results.Failed]) || any([results.Incomplete])
    error('runAllTests:failed', '%d test(s) failed, %d incomplete.', nnz([results.Failed]), nnz([results.Incomplete]));
end
fprintf('\nAll %d tests passed.\n', numel(results));
end
