function [xPred,PPred] = predict(x, P, F, Q)
%--------------------------------------------------------------------------
% predict:              Kalman filter prediction: Propagate the state estimate 
%                       and covariance using the dynamic model. 
%
%   Inputs:
%       x               - Previous state estimate       [nState x 1]
%       P               - Previous state covariance     [nState x nState]
%       F               - State transition matrix       [nState x nState]
%       Q               - Discrete-time process noise covariance [nState x nState]
%
%   Outputs:
%       x               - Predicted state estimate      [nState x 1]
%       P               - Predicted state covariance    [nState x nState]
%
%--------------------------------------------------------------------------

% Predict state mean
xPred = F * x;

% Predict state covariance
PPred = F * P * F' + Q;

end