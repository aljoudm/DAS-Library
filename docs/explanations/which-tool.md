# Which tool should I use?

This toolbox complements the tools below; it does not replace them. The statements about the other tools come from their own documentation pages (read on 2026-12-26); where a page did not say, this page does not say either.

| You want to | Use |
|---|---|
| process or read many recorded DAS files from many formats (Python) | DASCore (documentation: format I/O, processing, visualisation; LGPL), DASPy (processing of DAS data, MIT), Xdas (managing, processing and visualising DAS data, lazy and larger-than-memory; GPL-3.0) |
| simulate the optics of a phase-sensitive OTDR for an intrusion event (pulse, gauge length, noise) in MATLAB, make labelled data, and test a detector | this toolbox |
| model seismic waves as DAS sees them | ExploreDAS, described on the MathWorks video page as an open-source MATLAB tool for modelling and imaging fibre-optic DAS seismic data (its own documentation was not read) |

The documentation pages of DASCore, DASPy and Xdas that were read do not describe the simulation of DAS data. This toolbox writes a DASCore-readable file (`dasim.exportDASCore`), so that simulated recordings can be processed there.

Sources: dascore.org, github.com/DASDAE/dascore, daspy-tutorial.readthedocs.io, github.com/HMZ-03/DASPy, xdas.readthedocs.io, github.com/xdas-dev/xdas, and the MathWorks video page for ExploreDAS.
