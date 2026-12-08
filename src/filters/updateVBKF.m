function [x, P, residuals, info] = updateVBKF(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs, cfgVbkf)
%--------------------------------------------------------------------------
% updateVBKF:       Variational Bayesian-based EKF (V-EKF) filter update: Correct the predicted state estimate 
%                   and covariance using code measurements and incorporating a 
%                   probabilistic outlier rejection mechanism. 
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
%       cfgVbkf             - Configuration parameters for the Variational-based filters [struct]


%   Outputs:
%       x                   - Updated state estimate      [nState x 1]
%       P                   - Updated state covariance    [nState x nState]
%       info                - Structure containing the  Variational-based filter weights 
%                               and number of iteration required for the loop  [struct]
%       residuals           - Measurement residuals       [nObs x 1]
%
%--------------------------------------------------------------------------

% Get number of states
[~, nState] = stateIndex(nCons);

% Make sure measurement vector is a column
y = y(:);

% Obtaining the observation model and covariance matrix from the predicted state
[hx,H,R] = observationModel(xPred, satPos, nObs, clkMatrix, nCons, stdObs);

% Extract the diagonal values from the covariance matrix to use them later
if isvector(R)
    rDiag = R(:);
else
    rDiag = diag(R);
end

priorE = cfgVbkf.priorMean*cfgVbkf.priorConcentration * ones(nObs,1);
priorF = (1-cfgVbkf.priorMean)*cfgVbkf.priorConcentration * ones(nObs,1);

% Initialization of the vector which indicate whether measurements are or not outliers
inlier_probability=ones(nObs,1);

% Saving in memory the previous iteration 
xPreviousIteration = xPred;

% Main loop to estimate the probabilistic outlier indicators along with the update of the state 
for iteration = 1:cfgVbkf.maxIter

    % Inlier detector
    inlier_idx = find(inlier_probability > cfgVbkf.inlierThreshold);


    % 1. Variational state update: q(x)

    % No inliers are present, so there is no update
    if isempty(inlier_idx) || length(inlier_idx) < cfgVbkf.minNumberInliner
        x = xPred;
        P = PPred;
        info.weights = inlier_probability;
        info.iterations = iteration;
        return;
    end

    % Updating the state only with the inliers
    Ruse = diag( rDiag(inlier_idx) ./ max(inlier_probability(inlier_idx), eps) );
    % % % % Ruse = diag(R(inlier_idx)); 
    Huse = H(inlier_idx, :);
    yuse = y(inlier_idx);
    hxuse = hx(inlier_idx);

    % Update state  (Joseph covariance form)
    S = Huse*PPred*Huse' + Ruse;
    K = (PPred*Huse') / S;
    xNew = xPred + K*(yuse-hxuse);
    I_KH = eye(nState) - K*Huse;
    PNew = I_KH*PPred*I_KH' + K*Ruse*K';
    PNew = (PNew + PNew') / 2;

    % 2. Expected squared measurement residuals
    % Update the expected squared residual for all measurements
    [hxNew,HNew,~] = observationModel(xNew, satPos, nObs, clkMatrix, nCons, stdObs);
    residuals = y - hxNew;
    residualVariance = sum((HNew*PNew) .* HNew, 2);
    bDiag = residuals.^2 + max(residualVariance, 0);

    % 3. Variational Beta update: q(pi)
    % Update the Beta-Bernouilli parameters
    e = priorE + inlier_probability;
    f = priorF + 1 - inlier_probability;

    % 4. Variational Bernoulli update: q(z)

    % Posterior log odds
    logPosteriorOdds  = psi(e) - psi(f) - 0.5*bDiag./rDiag;
    % Update inlier probabilities for the measurements 
    inlier_probability = 1 ./ (1 + exp( -logPosteriorOdds ));
    
    

    % Convergence checker based on the difference between consequtive iterations
    change_state = norm(xNew - xPreviousIteration) / max(1,norm(xPreviousIteration)); 
    if norm(change_state) < cfgVbkf.convergenceThreshold
        break;
    end

    xPreviousIteration = xNew;
end

% Return the last estimated solution
x = xNew;
P = PNew;
info.weights = inlier_probability;
info.iterations = iteration;

end