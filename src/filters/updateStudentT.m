function [x, P, residuals, w] = updateStudentT(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs, cfgStudentt)
%--------------------------------------------------------------------------
% updateStudentT: Kalman filter update with Student-t pseudorange noise,
%                 solved with variational Bayes (mean-field). Each satellite
%                 gets a weight E[lambda_i] that scales its noise variance:
%                 R = diag(sigma^2 ./ E[lambda]). Large residuals give small
%                 weights, so those satellites count less in the update.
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
%       cfgStudentt         - Student-t parameters (nu, sigma, maxIter, weightTol) [struct]
%
%   Outputs:
%       x                   - Updated state estimate      [nState x 1]
%       P                   - Updated state covariance    [nState x nState]
%       residuals           - Pre-fit residuals y - h(xPred) [nObs x 1]
%       w                   - Weight E[lambda_i] per satellite (1 = nominal,
%                               << 1 = outlier)  [nObs x 1]
%
%--------------------------------------------------------------------------

% Student-t parameters assumed by the filter
nu     = cfgStudentt.nu;        % degrees of freedom
sigma2 = cfgStudentt.sigma^2;   % squared scale [m^2]

% Make sure measurement vector is a column
y  = y(:);
nx = length(xPred);
I  = eye(nx);

% Linearize once at the prediction (as in the EKF)
[hxPred, H] = observationModel(xPred, satPos, nObs, clkMatrix, nCons, stdObs);
residuals = y - hxPred;

% Start from the plain EKF update (all weights = 1)
w = ones(nObs, 1);
[x, P] = kfStep(w);

for it = 1:cfgStudentt.maxIter

    % lambda-step: weight of each satellite = E[lambda_i], from its
    % residual at the current estimate plus the uncertainty H*P*H'
    r  = y - observationModel(x, satPos, nObs, clkMatrix, nCons, stdObs);
    sP = sum((H * P) .* H, 2);
    wNew = (nu + 1) ./ (nu + (r.^2 + sP) / sigma2);

    % x-step: KF update with R = diag(sigma^2 ./ w)
    [x, P] = kfStep(wNew);

    % Stop when the weights no longer change
    converged = max(abs(wNew - w)) < cfgStudentt.weightTol;
    w = wNew;
    if converged
        break;
    end
end

P = (P + P') / 2;

    function [xU, PU] = kfStep(wK)
        R  = diag(sigma2 ./ wK);
        S  = H * PPred * H' + R;
        K  = PPred * H' / S;
        xU = xPred + K * residuals;
        PU = (I - K * H) * PPred;
    end

end
