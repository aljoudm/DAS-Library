function [r, w] = adCallCatch(f)
%ADCALLCATCH  Call f(); return struct(ok, id, msg, out) and the last warning (id, msg). Nothing is hidden: errors and warnings are recorded.
lastwarn('');
r = struct('ok', true, 'id', "", 'msg', "", 'out', []);
try
    r.out = f();
catch e
    r.ok = false;  r.id = string(e.identifier);  r.msg = string(e.message);
end
[wm, wi] = lastwarn;
w = struct('id', string(wi), 'msg', string(wm));
end
