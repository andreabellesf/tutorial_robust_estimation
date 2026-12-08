function [x, P, residuals, wOut, W] = updateGMM(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs, cfgGmm)
%--------------------------------------------------------------------------
% updateGMM:     Kalman filter with GMM pseudorange noise (GMM-EKF) update: 
%                Correct the predicted state estimate and covariance using code 
%                measurements and relying on GMM-based measurement noise modeling. 
%
%   Inputs:
%       xPred               - Predicted state estimate       [nState x 1]
%       PPred               - Predicted state covariance     [nState x nState]
%       y                   - Measurement vector             [nObs x 1]
%       satPos              - Satellite positions            [nState x nState]
%       nObs                - Number of observations         [1 x 1] (double)
%       clkMatrix           - Clock matrix indicating the corresponding GNSS 
%                               constellation for each observation [nState x nCons]
%       nCons               - Number of constellations available [1 x 1] (double)
%       stdObs              - GNSS code measurement noise STD [1 x 1] (double)
%       cfgGmm              - Configuration parameters for the Robust filters [struct]


%   Outputs:
%       x                   - Updated state estimate      [nState x 1]
%       P                   - Updated state covariance    [nState x nState]
%       wOut                - Posterior outlier probability per satellite
%       W                   - Component probabilities of each satellite, only
%                               used by GMM-EM (updateGMMEM) to learn the parameters
%
%--------------------------------------------------------------------------

% Get number of states
[~, nState] = stateIndex(nCons);

% Mixture parameters assumed by the filter (cfgGmm)
piK  = cfgGmm.weights(:).';       % component weights
muK  = cfgGmm.means(:).';         % component means [m]
varK = (cfgGmm.sigmas(:).').^2;   % component variances [m^2]

% Make sure measurement and state vector are columns
y = y(:);
x = xPred(:);
P = PPred;

% Innovations w.r.t. the prediction (for diagnostics, as in the EKF)
hxPred = observationModel(xPred, satPos, nObs, clkMatrix, nCons, stdObs);
residuals = y - hxPred;

wOut = zeros(nObs, 1);
K = numel(piK);
W = zeros(nObs, K);        % component probabilities of each satellite, only
% used by GMM-EM (updateGMMEM) to learn the parameters

for i = 1:nObs

    % 1. Linearize satellite i at the current estimate
    [hi, Hi] = observationModel(x, satPos(i, :), 1, clkMatrix(i, :), nCons, stdObs);
    nu = y(i) - hi;
    s  = Hi * P * Hi';
    PHt = P * Hi';

    % 2-3. Per-component update and log-weights
    xj = zeros(nState, K);
    Pj = zeros(nState, nState, K);
    logw = -inf(1, K);
    for j = 1:K                              % j = 1 nominal, j = 2 outlier
        Sj = s + varK(j);                    % innovation variance under hypothesis j
        Kj = PHt / Sj;                       % gain under hypothesis j
        xj(:, j)    = x + Kj * (nu - muK(j));  % state if hypothesis j is true
        Pj(:, :, j) = P - Kj * Sj * Kj';       % covariance if hypothesis j is true
        if piK(j) > 0                        % log(prior x likelihood) of hypothesis j
            logw(j) = log(piK(j)) - 0.5*log(2*pi*Sj) - 0.5*(nu - muK(j))^2 / Sj;
        end
    end

    % Normalize in the log domain (avoids underflow for large outliers)
    w = exp(logw - max(logw));
    w = w / sum(w);

    % 4. Collapse (moment matching): replace the K-component mixture by a
    % single Gaussian so that the next satellite starts from one Gaussian
    xNew = xj * w(:);
    PNew = zeros(nState);
    for j = 1:K
        dx = xj(:, j) - xNew;
        PNew = PNew + w(j) * (Pj(:, :, j) + dx * dx');
    end

    x = xNew;
    P = (PNew + PNew') / 2;
    wOut(i) = 1 - w(1);
    W(i, :) = w;
end

end

