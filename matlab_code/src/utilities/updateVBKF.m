function [xUpdated,PUpdated,residuals,info] = updateVBKF(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs, cfgVbkf)

% initialization of variables
nx = length(xPred);
ny = length(y);

% Save in memory all results
x_old_old=xPred;
P_old_old=PPred;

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

priorE = cfgVbkf.priorMean*cfgVbkf.priorConcentration * ones(ny,1);
priorF = (1-cfgVbkf.priorMean)*cfgVbkf.priorConcentration * ones(ny,1);

% Initialization of the vector which indicate whether measurements are or not outliers
inlier_probability=ones(ny,1);

% Saving in memory the previous iteration 
xPreviousIteration = xPred;

% Main loop to estimate the probabilistic outlier indicators along with the update of the state 
for iteration = 1:cfgVbkf.maxIter

    % Inlier detector
    inlier_idx = find(inlier_probability > cfgVbkf.inlierThreshold);


    % 1. Variational state update: q(x)

    % No inliers are present, so there is no update
    if isempty(inlier_idx) || length(inlier_idx) < cfgVbkf.minNumberInliner
        xUpdated = xPred;
        PUpdated = PPred;
        info.weights = inlier_probability;
        info.iterations = iteration;
        return;
    end

    % Updating the state only with the inliers
    Ruse = diag( rDiag(inlier_idx) ./ max(inlier_probability(inlier_idx), eps) ); % ---> DM: Why to inflate it??
    % % % % Ruse = diag(R(inlier_idx)); 
    Huse = H(inlier_idx, :);
    yuse = y(inlier_idx);
    hxuse = hx(inlier_idx);

    % Update state  (Joseph covariance form) ----> DM: is the Joseph form necessary? If so, shall we use it through all of our filters?
    S = Huse*PPred*Huse' + Ruse;
    K = (PPred*Huse') / S;
    xNew = xPred + K*(yuse-hxuse);
    I_KH = eye(nx) - K*Huse;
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
xUpdated = xNew;
PUpdated = PNew;
info.weights = inlier_probability;
info.iterations = iteration;

end