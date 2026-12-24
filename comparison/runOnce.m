function runOnce(script, origRoot, dasimRoot, outDir) %#ok<INUSD>
%RUNONCE  Run one comparison script in its own workspace (so that its variables cannot disturb the timing code).
eval(script);
end
