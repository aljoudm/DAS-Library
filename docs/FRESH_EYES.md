# Fresh-eyes check

The toolbox was installed as `.mltbx` into a clean MATLAB path (`restoredefaultpath`, no repository folder), and only `README.md` and the first tutorial were used; every code block was run as written. Places where one had to guess, and what was done:

| # | where | guess | change |
|---|---|---|---|
| 1 | README, Install | "double-click the .mltbx": there is no release to download | now: download the repository and `addpath("toolbox")`, or build the package (R2023a or later) |
| 2 | README, Install | "Tested on R2026a": is that the only release? | now points to `docs/RELIABILITY.md`, which lists the releases that passed |
| 3 | Tutorial 1, step 3 | the 100 Hz pulse-rate example printed nothing: what should one see? | the code prints the frequency at which the 100 Hz vibration appears |
| 4 | Tutorial 1 | what is a `Seed`, and where are unknown words explained? | one sentence and a link to the glossary |
| 5 | Tutorial 1 | which folder to be in for `addpath("toolbox")` | said in the first lines |

Second run after the changes: install, README block and tutorial 1 run without error; `dasim.about` and `help` work from the installed toolbox.

**Still difficult for a new user:** the waterfall figure is not explained (axes, the marker, the dashed true position); the meaning of `Coupling`, `Width` and `Position` in `dasim.event` is only in the help text; there is no released package yet to install with one click; the choice of a threshold (tutorial 3) needs knowing why quiet data must be checked.
