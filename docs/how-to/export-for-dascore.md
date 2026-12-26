# How to open a recording with DASCore

```matlab
dev = dasim.device("generic", FiberLength=100, PulseRate=1000);
out = dasim.process(dasim.simulate(dev, dasim.event("walking", Position=50), Duration=1, Seed=1));
f = fullfile(tempdir, "walk_dascore.h5");
dasim.exportDASCore(out, f, Overwrite=true);
```
In Python (DASCore 0.1.25 tested):
```python
import dascore as dc
patch = dc.read("walk_dascore.h5")[0]
print(patch.dims, patch.data.shape)     # ('time', 'distance') (samples, channels)
```
`tests/python/check_dascore.py` does this and compares values, time and distance in the GitHub Actions run.
