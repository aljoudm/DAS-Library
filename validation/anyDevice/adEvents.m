function ev = adEvents(s)
%ADEVENTS  Event list of one setting (one or two events).
ev = adOneEvent(s.Type, s.Position, s);
if strlength(string(s.Type2)) > 0
    ev = [ev adOneEvent(string(s.Type2), s.Position2, s)];
end
end

function e = adOneEvent(type, pos, s)
a = {"Position", pos, "Coupling", s.Coupling};
if ~isnan(s.Width), a = [a {"Width", s.Width}]; end
if s.Speed > 0 && any(string(type) == ["sine" "walking" "running" "animal" "vehicle"]), a = [a {"Speed", s.Speed, "Direction", s.Direction}]; end
if string(type) == "sine", a = [a {"Frequency", s.Frequency}]; end
e = dasim.event(string(type), a{:});
end
