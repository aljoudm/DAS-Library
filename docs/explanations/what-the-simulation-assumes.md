# What the simulation assumes

The optics (pulse, scattering, gauge length, noise) follow a model of a phase-sensitive OTDR. The events (walking, digging, vehicle, running, ...) are waveforms that we assumed, not measurements; `help dasim.event` states the status of each. The ground and the cable coupling are not modelled: an event is a stretch of fibre with a given elongation. A detector that works on the simulation has therefore shown that it works on the simulation; the statement about real recordings is in `validation/` and holds only for the cable that was tested.
