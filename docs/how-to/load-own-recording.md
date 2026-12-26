# How to load your own recording

`dasim.importRecording` takes a matrix of channels by time samples (or time by channels with `Orientation`), the sampling rate [Hz] and the channel spacing [m]. Reading a vendor file is not done by this toolbox: read the file with your own code (or DASCore/DASPy/Xdas) and pass the matrix.

```matlab
X = randn(100, 2000);                                   % your data: 100 channels, 2000 samples
out = dasim.importRecording(X, SamplingRate=500, ChannelSpacing=1);
hit = dasim.detect(out, EdgePad=true);                  % EdgePad=true for recorded data
```
For recordings, quiet data must be checked first (`dasim.checkQuiet`) and a baseline made from them (`dasim.channelBaseline`).
