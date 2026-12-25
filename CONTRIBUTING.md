# Contributing
* Base MATLAB only inside `toolbox/+dasim` (no toolbox functions such as `butter`, `filtfilt`, `prctile`, `parfor`).
* Every public function has a full help text (syntax, inputs with units, outputs, a runnable example, limits, See also) and an `arguments` block; every error message says what is wrong and how to correct it.
* Defaults and stored results do not change without a note in `CHANGELOG.md`; a new option is off by default.
* Add a test in `tests/` (MATLAB Testing Framework). Run everything with `buildtool test` (slow tests: `buildtool test -Slow`).
* No recordings, keys, local paths, or interrogator vendor names or data-sheet values in the repository; figures stay small (< 1 MB).
* A change of a number that a document reports is explained in the pull request.
