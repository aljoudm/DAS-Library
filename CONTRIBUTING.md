# Contributing
Every change comes as a pull request, and it is merged only when all tests pass (the GitHub Actions workflow `tests`).

## Rules
* Base MATLAB only inside `toolbox/+dasim` (no toolbox functions such as `butter`, `filtfilt`, `prctile`, `parfor`).
* Every public function has a full help text (syntax, inputs with units, outputs, a runnable `Example`, limits, See also) and an `arguments` block; every error message says what is wrong and how to correct it.
* Defaults and stored results do not change without a note in `CHANGELOG.md`; a new option is off by default.
* Add a test in `tests/`. Run everything with `buildtool test` (slow tests: `buildtool testSlow`) or `cd tests; runAllTests`. The number of tests must not go down.
* No recordings, keys, local paths, or interrogator vendor names or data-sheet values in the repository; figures stay small (< 1 MB).
* A change of a number that a document reports is explained in the pull request; `docs/RELIABILITY.md` stays true.

## Adding your own event type or detector
You do not need to change the toolbox: see [how to add your own event type](docs/how-to/add-own-event-type.md) (the `custom` event) and [how to test your own detector](docs/how-to/add-own-detector.md) (`dasim.evaluate` takes any function handle). If you think it belongs in the toolbox, open a pull request with the code, a test and a help text with an example.
