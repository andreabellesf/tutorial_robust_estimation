function [x, P, residuals, bestInliers] = updateCEKF(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs, cfgCekf)
%--------------------------------------------------------------------------
% updateCEKF:    Consensus-based EKF (C-EKF) update: select a consistent
%                subset of pseudoranges with snapshot RANSAC and run the
%                EKF update with those inliers only.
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
%       cfgCekf             - Configuration parameters for the C-EKF [struct]
%
%   Outputs:
%       x                   - Updated state estimate      [nState x 1]
%       P                   - Updated state covariance    [nState x nState]
%       residuals           - Pre-fit residuals of the inliers, NaN for
%                               rejected observations      [nObs x 1]
%       bestInliers         - Indices of accepted observations
%
%--------------------------------------------------------------------------

[idx, nState] = stateIndex(nCons);

% SPP solution of the current epoch (reference for RANSAC)
sppState.x = nan(nState, 1);
sppState.P = nan(nState);

[posSPP, clkSPP, ~, ~, ~, ~] = MultiGNSS_Snapshot( y, satPos, 'nCons', nCons, 'clkMatrix', clkMatrix);

sppState.x(idx.pos) = posSPP;
sppState.x(idx.clk) = clkSPP;

% Consensus: indices of the observations kept
[bestInliers, ~] = snapshotRANSAC( y, satPos, clkMatrix, xPred, PPred, sppState, nCons, stdObs, cfgCekf);

% EKF update with the inliers only
[x, P, residualsInliers] = updateEKF(xPred, PPred, y(bestInliers), satPos(bestInliers,:), ...
    length(bestInliers), clkMatrix(bestInliers, :), nCons, stdObs);

residuals = nan(nObs, 1);
residuals(bestInliers) = residualsInliers;

end
