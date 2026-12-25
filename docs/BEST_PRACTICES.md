# Checklist against "MATLAB Toolbox Best Practices" (github.com/mathworks/toolboxdesign)
Status: done / not done / n.a. (not applicable). The state is that of the last commit; the plan to close "not done" rows is in PLAN_STRUCTURE.md.

| Rule of the guide | Status | Reason / where |
|---|---|---|
| Root folder: short name, no word "toolbox", letters/digits/underscores | not done | the clone folder is chosen by the user; the repository will be renamed by the owner to `dasSimulation` (decided). Nothing in the code depends on the folder name |
| README.md in the root: short, user-first, install, pointer to GettingStarted | done in E | README shortened; long tables moved to `docs/` |
| License file in the root | done | `license.txt` (MIT) |
| Images of the README in `images/` | done in E | `images/` |
| Everything for users in `toolbox/` | done in E | `toolbox/+dasim`, `toolbox/profiles`, `toolbox/doc`, `toolbox/examples` |
| Internal code in a `<name>.internal` namespace | done | `+dasim/+internal` |
| `doc/GettingStarted.mlx` in `toolbox/` | done in E | `toolbox/doc/GettingStarted.mlx` (shows on install) |
| `examples/` as Live Scripts | done | six `.mlx`, one question each (sources in `buildUtilities/exampleSources`) |
| Argument validation with `arguments` blocks, tab completion | partly | `arguments` blocks in all public functions, name-value choices with `mustBeMember`; `functionSignatures.json` added in E for the function names, options and choices |
| Apps in `apps/` | n.a. | no app |
| MEX in `cpp/` | n.a. | base MATLAB only, no compiled code |
| Packaged as `.mltbx` | done in E | built by `buildtool package`; not under version control |
| MATLAB Project (`.prj`) named as the root, in the root | not done | the project file carries the folder name that the owner will change; to be added after the rename. Packaging uses the `buildfile` task meanwhile |
| Toolbox icon named as the root | not done | no icon image yet |
| `.mltbx` output in `release/`, not under source control | done in E | `release/` in `.gitignore` |
| Human-readable toolbox name "DAS Simulation Toolbox" | done in E | package metadata |
| Semantic versioning | done in E | `0.x` before the first release; `CHANGELOG.md` |
| Tests with the MATLAB Testing Framework in `tests/` in the root | done | function-based tests, `tests/runAllTests.m`, run by `buildtool test` |
| GitHub Actions on several releases | done in E | `.github/workflows/test.yml` (matrix of releases that were really tested) |
| `.gitignore` / `.gitattributes` in the root; MathWorks template | partly | `.gitignore` of the project; `.gitattributes` added in E |
| Packaging and shipping scripts in `buildUtilities/` | done in E | `buildUtilities/` |
| `buildtool` with `buildfile.m` in the root | done in E | tasks `check`, `test`, `examples`, `package` |
| "Open in MATLAB Online" badge | not done | needs the final repository name; added by the owner after the rename |
| File Exchange badge | n.a. | no File Exchange entry |
| Minimum release stated only where the tests pass | done in E | see `docs/PLAN_STRUCTURE.md`, tested releases |
