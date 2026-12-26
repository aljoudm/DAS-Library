# Reliability

Every claim in the README, the test or study behind it, the number with its interval, and the known limit. A claim without a row here is not made.

| Claim (README) | Evidence | Number | Known limit |
|---|---|---|---|
| Simulates a phase-sensitive OTDR recording of events | `tests/` (121 tests), comparison with the original engine in `comparison/` | recovered elongation identical when settings are identical (difference 0) | optics only; event waveforms are assumptions |
| Doubling a small elongation doubles the recovered signal | `tests/test_reliability.m` `testDoublingElongationDoublesSignal` | ratio 2 within 2 % | small elongations (linear range) |
| Moving an event moves the detection by the same distance | `testMovingEventMovesDetection` | within 3 channel spacings | one event type, one seed |
| Same seed gives the same result; global random stream untouched | `testSameSeedSameResult`, `testSeedDoesNotTouchGlobalStream` | identical | same toolbox version and MATLAB generator |
| Two far-apart events do not influence each other | `testFarEventsDoNotInfluenceEachOther` | sum of single recordings within 5 % of the maximum | noise-free |
| A saved result can be repeated from its stored version, options and seed | `testRecordingRepeatsFromStoredInformation`, `testThresholdRepeatsFromStoredInformation`, `testEvaluateStoresVersionAndOptions`, `testDatasetFileStoresVersionAndOptions` | identical | same version |
| Wrong inputs stop with a clear message | `testWrongInputsStop` (29 calls), `testNaNInRecordingIsRefused` | every call errors with an identifier and a message > 25 characters | public functions listed in the test |
| Every example and README code block runs | `tests/test_examples.m` | all help examples, README and docs blocks, all Live Scripts | figures not checked by eye |
| Writes a file that DASCore opens | `tests/test_dascore.m`, `tests/python/check_dascore.py` in GitHub Actions | values, time and distance equal (DASCore 0.1.25) | other versions untested |
| Detection on real recordings (Brno cable, 16 recordings) | `validation/FINAL_RESULTS.md`, `validation/MULTI_ALARM_RESULTS.md` | default detector 0.40 found within 10 m (0.22 to 0.60 over recordings); first three alarms 0.61 (0.41 to 0.77), random alarms 0.31 | one cable; recordings seen during development; hidden activity in "quiet" data |
| Simulated and real recordings differ in noise level | `validation/MONTE_CARLO_RESULTS.md` addendum 2 | median score of quiet windows: simulated 29.2, real 8.8 (about 3 times) | noise model D; gap not closed |
| Tested on MATLAB releases | `.github/workflows/test.yml` | see the table at the end of this file | the minimum release is the oldest that passed |

## Releases and systems
Only R2026a on Windows has been run so far (all tests pass, 121 fast and slow plus the new ones). The GitHub Actions matrix (R2022a to latest on Linux; R2024a and latest on Windows and macOS) runs after the next push; this table is filled from its result.
