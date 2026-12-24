function p = pulseShape(dev)
%PULSESHAPE  Probe pulse shape on the fine distance grid (column vector, peak 1).
%   From DAS-Simulation pulse.m. The pulse "seen" along the fibre is Resolution long,
%   i.e. round(Resolution / FineSpacing) fine cells. Power is already in the scatterers.
Np = round(dev.Resolution / dev.FineSpacing);
switch lower(dev.PulseShape)
    case 'rect'
        p = ones(Np, 1);
    case 'gauss'
        % tau is the FWHM of the power, so Np cells = FWHM of |p|^2
        sig_pow = Np / (2*sqrt(2*log(2)));   % std of power profile
        sig_fld = sig_pow * sqrt(2);         % field is wider by sqrt(2)
        n = (-ceil(3*sig_fld):ceil(3*sig_fld))';
        p = exp(-n.^2 / (2*sig_fld^2));
    otherwise
        error('dasim:device:badValue', 'Unknown PulseShape "%s". Use rect or gauss.', dev.PulseShape);
end
end
