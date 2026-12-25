function F = fiber(dev, opts)
%DASIM.FIBER  Static Rayleigh "fingerprint" of the fibre at rest.
%
%   F = dasim.fiber(dev, Seed=1, StartDistance=0)
%
%   Adapted from DAS-Simulation fiber_model.m (no clc, no printing, local random stream). The fibre
%   is Nscat random scatterers with circular-Gaussian reflection coefficients (Rayleigh amplitude,
%   uniform phase) and round-trip phase 2*beta*z, summed onto the fine grid. One stream
%   RandStream('mt19937ar','Seed',Seed) is used, drawn in the original order: positions, then the
%   real parts, then the imaginary parts.
%
%   StartDistance [m]: the simulated window starts this far along a longer fibre, so the launched
%   power is lowered by the round-trip loss exp(-2*alpha*StartDistance), as das_window.m does.
%
%   F.h0 impulse response (Nfine x 1), F.att round-trip field attenuation, F.z_fine, F.z_k, F.r_k,
%   F.P0 effective launched power [W], F.P_bs0 mean backscattered power at z = 0 [W].
%
%   Example
%     dev = dasim.device("generic", FiberLength=200);  fib = dasim.fiber(dev, Seed=1);
%
%   LIMITS. The scatterers are random draws; the same seed gives the same fibre.
%
%   See also dasim.simulate, dasim.device.

arguments
    dev (1,1) struct
    opts.Seed = 1
    opts.StartDistance = 0
end
dasim.internal.checkSeed(opts.Seed);
if ~(isnumeric(opts.StartDistance) && isscalar(opts.StartDistance) && isfinite(opts.StartDistance) && opts.StartDistance >= 0)
    error('dasim:simulate:badStartDistance', 'StartDistance must be a finite number >= 0 (got %s).', mat2str(opts.StartDistance));
end

Nfine   = dev.NumChannels * dev.Oversampling;
dz_fine = dev.FineSpacing;
z_fine  = (0:Nfine-1) * dz_fine;
L_sim   = Nfine * dz_fine;

s = RandStream('mt19937ar', 'Seed', opts.Seed);

F.Nscat = round(L_sim * dev.ScatterersPerMetre);
F.z_k   = sort(rand(s, F.Nscat, 1) * L_sim);

P0 = dev.PeakPower * exp(-2 * dev.AlphaPower * opts.StartDistance);
sigma2 = P0 * dev.CaptureFactor * dev.AlphaPower / dev.ScatterersPerMetre;   % mean |r_k|^2 [W]
F.r_k  = sqrt(sigma2/2) * (randn(s, F.Nscat, 1) + 1j*randn(s, F.Nscat, 1));

v   = F.r_k .* exp(1j * 2 * dev.Beta * F.z_k);
idx = min(floor(F.z_k / dz_fine) + 1, Nfine);
F.h0 = accumarray(idx, real(v), [Nfine 1]) + 1j * accumarray(idx, imag(v), [Nfine 1]);

F.att    = exp(-dev.AlphaPower * z_fine(:));
F.z_fine = z_fine;
F.P0     = P0;
F.P_bs0  = P0 * dev.CaptureFactor * dev.AlphaPower * dev.Resolution;
end
