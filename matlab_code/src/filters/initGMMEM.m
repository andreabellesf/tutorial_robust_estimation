function emState = initGMMEM(cfgGmmem)
%--------------------------------------------------------------------------
% initGMMEM:     Initial state of the online EM used by the GMM-EM-EKF
%                (see updateGMMEM.m).
%
%   Inputs:
%       cfgGmmem            - Configuration parameters for the GMM-EM-EKF [struct]
%
%   Outputs:
%       emState             - Online EM state [struct]
%                               .gmm    mixture parameters (start from cfgGmmem.init)
%                               .stats  running sufficient statistics (zero)
%                               .prior  prior sufficient statistics: the initial
%                                       parameters count as priorStrength measurements
%
%--------------------------------------------------------------------------

% Start from the neutral design
emState.gmm = cfgGmmem.init;

% Running totals of the data: weighted count, sum and sum of squares
emState.stats.n = [0 0];
emState.stats.s = [0 0];
emState.stats.q = [0 0];

% Prior: the starting values count as priorStrength measurements
piK  = emState.gmm.weights;
muK  = emState.gmm.means;
varK = emState.gmm.sigmas.^2;

emState.prior.n = cfgGmmem.priorStrength * piK;
emState.prior.s = emState.prior.n .* muK;
emState.prior.q = emState.prior.n .* (varK + muK.^2);

end
