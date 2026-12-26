"""Open a file written by dasim.exportDASCore with DASCore and compare values, time and distance with the reference written next to it.
Usage: python check_dascore.py file.h5 reference.json   (reference.json: written by buildUtilities/writeDASCoreCheck.m)"""
import json
import sys

import dascore as dc
import numpy as np


def main(path, ref_path):
    with open(ref_path) as f:
        ref = json.load(f)
    patch = dc.read(path)[0]
    assert patch.dims == ("time", "distance"), patch.dims
    data = np.asarray(patch.data)
    assert data.shape == (ref["n_time"], ref["n_distance"]), (data.shape, ref)
    # values: a fixed set of samples (time index, distance index, value)
    for it, ic, val in ref["samples"]:
        assert np.isclose(data[it, ic], val, rtol=1e-12, atol=0), (it, ic, data[it, ic], val)
    t = patch.coords.get_array("time").astype("datetime64[ns]").astype("int64") * 1e-9
    d = np.asarray(patch.coords.get_array("distance"), dtype=float)
    assert np.allclose(t - t[0], np.asarray(ref["time_s"]) - ref["time_s"][0], rtol=0, atol=1e-6), "time axis"
    assert np.allclose(d, np.asarray(ref["distance_m"]), rtol=0, atol=1e-9), "distance axis"
    print("DASCore", dc.__version__, "opened", path, "- values, time and distance agree with the reference")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
