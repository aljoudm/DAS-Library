function checkEventInside(dev, position, width, name)
%CHECKEVENTINSIDE  Error if an event section [position-width/2, position+width/2] is not on the fibre.
%   Same test as define_events.m ("Event ... lies outside the fiber"), range 0 .. simulated length.
%   position and width in metres along the fibre.
if nargin < 4, name = "event"; end
Lsim = dev.NumChannels * dev.Oversampling * dev.FineSpacing;     % length covered by the fine grid
if position - width/2 < 0 || position + width/2 > Lsim
    error('dasim:event:outsideFiber', ...
        'Event "%s" at %.4g m (section %.4g m wide) lies outside the fibre (0 to %.6g m). Give a Position in metres from the start, at least half the width from both ends, or a smaller Width.', ...
        name, position, width, Lsim);
end
end
