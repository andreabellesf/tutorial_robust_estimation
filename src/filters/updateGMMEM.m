function [x, P, residuals, wOut, emState] = updateGMMEM(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs, cfgGmmem, emState)
%--------------------------------------------------------------------------
% updateGMMEM:   Adaptive GMM-EKF update: GMM update with the current
%                mixture parameters (updateGMM), followed by one online EM
%                step that learns the parameters used at the next epoch.
%                The nominal component is kept fixed; the mixture weights
%                and the outlier mean/std are learned.
%
%   Inputs:
%       xPred               - Predicted state estimate       [nState x 1]
%       PPred               - Predicted state covariance     [nState x nState]
%       y                   - Measurement vector             [nObs x 1]
%       satPos              - Satellite positions            [nObs x 3]
%       nObs                - Number of observations         [1 x 1] (double)
%       clkMatrix           - Clock matrix indicating the corresponding GNSS
%                               constellation for each observation [nObs x nCons]
%       nCons               - Number of constellations available [1 x 1] (double)
%       stdObs              - GNSS code measurement noise STD [1 x 1] (double)
%       cfgGmmem            - Configuration parameters for the GMM-EM-EKF [struct]
%       emState             - Online EM state from initGMMEM / previous epoch:
%                               .gmm    current mixture parameters
%                               .stats  running (forgotten) sufficient statistics
%                               .prior  prior sufficient statistics
%
%   Outputs:
%       x                   - Updated state estimate      [nState x 1]
%       P                   - Updated state covariance    [nState x nState]
%       residuals           - Pre-fit residuals y - h(xPred) [nObs x 1]
%       wOut                - Posterior outlier probability per satellite
%       emState             - Updated EM state (parameters for the next epoch)
%
%--------------------------------------------------------------------------

%% GMM update with the current mixture parameters

[x, P, residuals, wOut, W] = updateGMM(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs, emState.gmm);

%% Online EM step: new parameters for the next epoch

lambda = cfgGmmem.forgetting;

% E-step: W (satellites x components) comes from updateGMM.
% Residuals at the updated state and their uncertainty H*P*H'
[h, H] = observationModel(x, satPos, nObs, clkMatrix, nCons, stdObs);
r  = y - h;
sP = sum((H * P) .* H, 2);

% Add this epoch to the running totals (older epochs fade with lambda)
stats = emState.stats;
stats.n = lambda * stats.n + sum(W, 1);
stats.s = lambda * stats.s + r.' * W;
stats.q = lambda * stats.q + (r.^2 + sP).' * W;

% M-step: nominal component fixed, learn weights and outlier mean/std
prior = emState.prior;
nT = stats.n + prior.n;  sT = stats.s + prior.s;  qT = stats.q + prior.q;
piNew = max(nT / sum(nT), cfgGmmem.piMin);
mu2   = max(sT(2) / nT(2), 0);                                  % outlier bias >= 0
var2  = qT(2)/nT(2) - 2*mu2*sT(2)/nT(2) + mu2^2;                % E[(r - mu2)^2]
var2  = max(var2, cfgGmmem.varMinFactor * emState.gmm.sigmas(1)^2);

emState.gmm.weights   = piNew / sum(piNew);
emState.gmm.means(2)  = mu2;
emState.gmm.sigmas(2) = sqrt(var2);
emState.stats = stats;

end
