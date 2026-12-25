function checkSeed(seed)
%CHECKSEED  Seed must be a non-negative integer; seed+5 must still be a valid generator seed.
if ~(isnumeric(seed) && isscalar(seed) && isreal(seed) && isfinite(seed) && seed >= 0 && seed == fix(seed) && seed <= 2^32 - 6)
    error('dasim:simulate:badSeed', 'Seed must be one non-negative integer up to 2^32-6 (got %s).', mat2str(seed));
end
end
