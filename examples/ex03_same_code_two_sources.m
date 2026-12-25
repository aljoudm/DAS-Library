function ex03_same_code_two_sources(h5File)
% EX03_SAME_CODE_TWO_SOURCES  The same analysis lines on a simulated and on a real recording. Only the source line changes.
%
%   ex03_same_code_two_sources                 simulated recording only
%   ex03_same_code_two_sources("path/to/running_2023-04-17T122413+0100.h5")     simulated, then a real one
%
%   The real recording is a file of the public Brno DAS dataset (Tomasov et al. 2025, doi 10.1038/s41597-025-05088-4, CC BY), which you download yourself.
%   Its raw data are integer counts of unknown unit, 20 kHz, 1.0209523 m between channels, gauge length not given: so Units and GaugeLength stay "unknown"
%   and dasim.detect (whose score is a ratio) and dasim.plotWaterfall (which then shows the numbers as they are) work without them.
%   The window below (8 s, channels 90-389 of a recording of a person running at about channel 240) is an arbitrary choice made for this example.
%   Nothing here is tuned: dasim.detect is called with its defaults. The simulated event has Coupling=3: with Coupling=1 the default detector often picks a faded channel on this device (3 seeds of 3 failed at 1, 3 of 3 worked at 3).
arguments
    h5File (1,1) string = ""
end
addpath(fileparts(fileparts(mfilename('fullpath'))));        % the folder that contains +dasim

for source = ["simulated" "real"]
    % ---------------- the ONLY lines that differ ----------------
    if source == "simulated"
        dev = dasim.device("generic", ChannelSpacing=1.0209523, Resolution=2, PulseRate=500, FiberLength=306.3);
        out = dasim.process(dasim.simulate(dev, dasim.event("running", Position=153, Coupling=3), Duration=8, Seed=7));
    else
        if h5File == "", fprintf('\n(no file given: the real recording is skipped)\n'); break, end
        out = dasim.importRecording(h5File, Dataset="/Acquisition/Raw[0]/RawData", SamplingRate=20000, ChannelSpacing=1.0209523, ...
                                    Channels=[90 389], Samples=[168101 328100], UnwrapPeriod=65536, RemoveMean=true, Decimate=40);
    end
    % ---------------- the same analysis for both ----------------
    hit = dasim.detect(out);
    fprintf('\n%s: %d channels, %.1f s at %g Hz\n', source, size(out.dL, 1), out.t(end), out.fs);
    fprintf('  detected position %.1f m   score %.1f\n', hit.position, hit.score);
    fig = dasim.plotWaterfall(out, hit, Visible=false);
    file = fullfile(tempdir, "ex03_" + source + ".png");
    exportgraphics(fig, file, 'Resolution', 150);  close(fig);
    fprintf('  figure saved: %s\n', file);
end
end
