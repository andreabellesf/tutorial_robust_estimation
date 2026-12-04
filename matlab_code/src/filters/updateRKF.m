function [x, P, info, residuals] = updateRKF(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs, robustLossFunction, cfgRkf)
%--------------------------------------------------------------------------
% updateRKF:     M-estimation robust EKF (R-EKF) update: Correct the predicted state estimate 
%                and covariance using code measurements and employing a robust loss function 
%                       according to 'robustLossFunction'. 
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
%       robustLossFunction  - Name of the robust loss function used by the filter
%                               (e.g., 'Huber', 'Tukey', 'Cauchy').
%       cfgRkf              - Configuration parameters for the Robust filters [struct]


%   Outputs:
%       x                   - Updated state estimate      [nState x 1]
%       P                   - Updated state covariance    [nState x nState]
%       info                - Structure containing the robust filter weights 
%                               and number of iteration required for the
%                               Robust EKF loop  [struct]
%       residuals           - Measurement residuals       [nObs x 1]
%
%--------------------------------------------------------------------------

% Get number of states
[~, nState] = stateIndex(nCons);

% Make sure measurement vector is a column
y = y(:);

% Compute measurement noise covariance matrix R (no weighted)
[~,~,R] = observationModel(xPred, satPos, nObs, clkMatrix, nCons, stdObs);

[L,~] = chol(R,'lower');

% Prior information matrix
Yminus = PPred \ eye(nState);

% Initialization of weights as identity matrix (same weight = 1 for all observations)
W = eye(nObs);
w = diag(W);

xIter = xPred;
errorState = zeros(nState,1);

% Robust EKF loop
for it = 1:cfgRkf.maxIter

    % Re-compute predicted measurement vector hx and measurement matix H
    % evaluated at current estimate xIter (re-linearization)
    [h,H,~] = observationModel(xIter, satPos, nObs, clkMatrix, nCons, stdObs);

    % Compute measurement residuals
    residuals = y - h;

    % Compute new (weighted!) measurement noise covariance matrix
    newRminus = L.' \ W / L;

    % Information-form filter
    HtRminus = H.' * newRminus;
    HtRminusH = HtRminus * H;
    yplus = HtRminus * residuals + HtRminusH * errorState;
    Yplus = Yminus + HtRminusH;

    errorState = ( Yplus\yplus);

    xNew = xPred + errorState;

    % Compute normalized residuals
    u = L \ residuals;

    % Compute robust weights
    w = robustWeights(u, robustLossFunction, cfgRkf);
    w = w(:);
    W = diag(w);

    % Convergence
    dxConv = norm(xNew-xIter);

    xIter = xNew;

    if dxConv < cfgRkf.stateTol
        break
    end

end

% Final state
x = xIter;
P = Yplus \ eye(nState);

% Information output
info.iterations   = it;
info.weights      = w;

end