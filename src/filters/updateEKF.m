function [x, P, residuals] = updateEKF(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs)
%--------------------------------------------------------------------------
% updateEKF:     Kalman filter update: Correct the predicted state estimate 
%                and covariance using measurements. 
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


%   Outputs:
%       x                   - Updated state estimate      [nState x 1]
%       P                   - Updated state covariance    [nState x nState]
%       residuals           - Measurement residuals       [nObs x 1]
%
%--------------------------------------------------------------------------

% Get number of states
[~, nState] = stateIndex(nCons);

% Make sure measurement vector is a column
y = y(:);

% Compute predicted measurement vector hx, measurement matix H and 
% measurement noise covariance matrix R
[hx,H,R] = observationModel(xPred, satPos, nObs, clkMatrix, nCons, stdObs);

% Compute measurement residuals
residuals = y - hx;

% Compute innovation covariance
S = H * PPred * H' + R;

% Compute Kalman gain
K = PPred * H' / S;

% Update state
x = xPred + K * residuals;

% Update state covariance
I = eye(nState);
P = (I - K * H) * PPred;

end