# Checklist against "MATLAB Toolbox Best Practices" (github.com/mathworks/toolboxdesign)
Status: done / not done / n.a. (not applicable). The state is that of the last commit.

| Rule of the guide | Status | Reason / where |
|---|---|---|
| Root folder: short name, no word "toolbox", letters/digits/underscores | done | the repository is `dasSimulation`; nothing in the code depends on the folder name of a clone |
| README.md in the root: short, user-first, install, pointer to GettingStarted | done | README under 400 words; the pointer to `toolbox/doc/GettingStarted.mlx` follows the installation |
| License file in the root | done | `license.txt` (MIT) |
| Images of the README in `images/` | done | `images/` |
| Everything for users in `toolbox/` | done | `toolbox/+dasim`, `toolbox/profiles`, `toolbox/doc`, `toolbox/examples`; the package contains only this folder |
| Internal code in a `<name>.internal` namespace | done | `+dasim/+internal` |
| `doc/GettingStarted.mlx` in `toolbox/` | done | `toolbox/doc/GettingStarted.mlx` (shown on install) |
| `examples/` as Live Scripts | done | six `.mlx`, one question each (plain-text sources in `buildUtilities/exampleSources`) |
| Argument validation with `arguments` blocks, tab completion | done | an `arguments` block in every public function that takes inputs (including `comparePath`); `dasim.about` and `dasim.version` take no inputs (about has only an optional output), so there is nothing to validate; `functionSignatures.json` gives name-value choices |
| Apps in `apps/` | n.a. | no app |
| MEX in `cpp/` | n.a. | base MATLAB only, no compiled code |
| Packaged as `.mltbx` | done | `buildtool package` (R2023a or later), `ToolboxOptions` on the folder `toolbox/` |
| MATLAB Project named as the root folder, in the root, with `resources/project` under source control | done | `dasSimulation.prj` and `resources/project/` (a MATLAB Project; the project path is `toolbox`). The packaging does not use the project: it uses `ToolboxOptions` from `toolbox/`. The older Toolbox Packaging Tool file (`toolboxPackaging.prj`) is not used and not kept |
| Toolbox icon named as the root folder, in `images/`, under source control | done | `images/dasSimulation.png` (256 x 256), used as the toolbox image of the package |
| `.mltbx` output in `release/`, not under source control | done | `release/` in `.gitignore` |
| Human-readable toolbox name "DAS Simulation Toolbox" | done | package metadata in `buildUtilities/packageToolbox.m` |
| Semantic versioning | done | `0.x` before the first release; `CHANGELOG.md`; `dasim.version` |
| Tests with the MATLAB Testing Framework in `tests/` in the root | done | function-based tests, `tests/runAllTests.m`, `buildtool test` |
| GitHub Actions on several releases | done | `.github/workflows/test.yml` (R2022a to the latest on Linux; R2024a and latest on Windows and macOS) |
| `.gitignore` / `.gitattributes` in the root | done | both in the root; the `.gitignore` is the project's own, not the MathWorks template |
| Packaging and shipping scripts in `buildUtilities/` | done | `buildUtilities/` |
| `buildtool` with `buildfile.m` in the root | done | tasks `check`, `test`, `testSlow`, `examples`, `package` (`check` needs R2023a or later) |
| "Open in MATLAB Online" badge | not done | left to the owner, who tests it first |
| File Exchange badge | n.a. | no File Exchange entry |
| Minimum release stated only where the tests pass | done | R2022a, the oldest release that passed; see `docs/RELIABILITY.md` |
| Guide: Toolbox Packaging Tool file `toolboxPackaging.prj` before R2025a | n.a. | packaging is done with `ToolboxOptions`, not with the tool |
