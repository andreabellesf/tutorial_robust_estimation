function filter = runGMMKF(scenario, sample, cfgFilters, learn)
%--------------------------------------------------------------------------
% runGMMKF:         Kalman filter with GMM pseudorange noise: sequential per-satellite
%                   Gaussian-sum update with moment-matching collapse (see updateGMM.m)
%                   With learn = false (GMM-KF), the mixture parameters stay fixed at the
%                   values in cfgFilters.gmm. With learn = true (GMM-EM-KF), the filter starts
%                   from cfgFilters.gmmem.init and keeps learning the parameters with EM.
%
%   Inputs:
%       scenario        - Contains time vector (.time), GroundTruth data and reference state 
%                           vector (.truth), GNSS data (.gnss) [struct]
%       sample          - Individual Monte Carlo realizations (GNSS measurements, 
%                           noise, outliers, satellite visibility)
%       cfgFilters      - Configuration parameters for the navigation filters [struct]
%                           noise model and contaimnated one (outliers profile) [struct]
%
%   Outputs:
%       filter       - Contains all filter estimation outputs (position, velocity, 
%                           clock offset, state covariance, innovations,
%                           weights...) as well as estimation performance metrics 
%                           (error, RMSE, NEES, residuals)  [struct]
%
%--------------------------------------------------------------------------

%% Initialization

% Simulation and state dimensions
nEpochs   = cfgFilters.nEpochs;
nCons     = cfgFilters.nCons;
stdObs = cfgFilters.stdObs;
nSatTotal = size(scenario.gnss.truePseudorange, 2);

% Validate GNSS measurement dimensions
expectedSize = [nEpochs, nSatTotal];

assert(isequal(size(sample.gnss.pseudorange), expectedSize), 'Pseudorange must be an nEpochs x nSatTotal matrix.');

assert(isequal(size(sample.gnss.satPosX), expectedSize) && ...
       isequal(size(sample.gnss.satPosY), expectedSize) && ...
       isequal(size(sample.gnss.satPosZ), expectedSize), ...
    'Satellite positions must be nEpochs x nSatTotal matrices.');

% State indexing and dimensions
[idx, nState] = stateIndex(cfgFilters.nCons);

% Preallocate filter outputs
filter.xEst      = nan(nState, nEpochs);
filter.P         = cell(1, nEpochs);
filter.idx       = idx;
filter.residuals = nan(nSatTotal, nEpochs);
filter.wOut = nan(nSatTotal, nEpochs);   % posterior outlier probability per satellite

% Preallocate estimation errors
errorEst    = nan(nState, nEpochs);
errorEstPos = nan(numel(idx.pos), nEpochs);
errorEstVel = nan(numel(idx.vel), nEpochs);

% Preallocate estimation consistency metrics
neesFullState = nan(1, nEpochs);
neesPos       = nan(1, nEpochs);
neesVel       = nan(1, nEpochs);

% Initialize state estimate and covariance
[x, P] = initializeState(cfgFilters);

%% Dynamic model

[F, Q] = dynamicModel(nCons, cfgFilters.trajectory.type, cfgFilters.dt, cfgFilters.accSigma, cfgFilters.clkSigma);

%% Online EM for the mixture parameters (GMM-EM only)

if learn
    cfgFilters.gmm = cfgFilters.gmmem.init;        % start from the neutral design
    lambda = cfgFilters.gmmem.forgetting;

    % Running totals of the data: weighted count, sum and sum of squares
    stats.n = [0 0];  stats.s = [0 0];  stats.q = [0 0];

    % Prior: the starting values count as priorStrength measurements
    piK = cfgFilters.gmm.weights;  muK = cfgFilters.gmm.means;  varK = cfgFilters.gmm.sigmas.^2;
    prior.n = cfgFilters.gmmem.priorStrength * piK;
    prior.s = prior.n .* muK;
    prior.q = prior.n .* (varK + muK.^2);
end

filter.gmmParams.pi    = nan(2, nEpochs);   % mixture parameters used at each epoch
filter.gmmParams.mu    = nan(2, nEpochs);
filter.gmmParams.sigma = nan(2, nEpochs);

%% Time loop
for k = 1:nEpochs

    %% Select valid satellite positions and GNSS measurement for current epoch k

    % Extract GNSS measurements and satellite positions at current epoch
    pseudorangeEpoch = sample.gnss.pseudorange(k,:);
    satPosEpoch = [ sample.gnss.satPosX(k,:); sample.gnss.satPosY(k,:); sample.gnss.satPosZ(k,:)];

    % Identify valid satellite observations
    [idxValidSat,~,nObsEpoch] = makeSvIndexEpoch(satPosEpoch, pseudorangeEpoch);

    % Construct constellation-specific clock mapping matrix (GPS and Galileo)
    idSatEpoch = sample.gnss.satId(k, idxValidSat);
    clockMatrix = false(nObsEpoch, nCons);
    clockMatrix(:,1) = startsWith(idSatEpoch, 'G');
    clockMatrix(:,2) = startsWith(idSatEpoch, 'E');

    % Extract valid satellite positions and form measurement vector
    satPos = satPosEpoch(:,idxValidSat).';
    pseudorange = pseudorangeEpoch(idxValidSat).';
    y = pseudorange(:);

    %% Init using SPP solution

    if k == 1
        % Get SPP for cross-checking
        [posSPP, clkSPP, ~, ~, ~, ~] = MultiGNSS_Snapshot( y, satPos, 'nCons', nCons, 'clkMatrix', clockMatrix);
        x(idx.pos) = posSPP;
        x(idx.clk) = clkSPP;
    end

    %% Prediction step

    [xPred,PPred] = predict(x, P, F, Q);

    %% Update step (GMM noise)

    filter.gmmParams.pi(:, k)    = cfgFilters.gmm.weights(:);
    filter.gmmParams.mu(:, k)    = cfgFilters.gmm.means(:);
    filter.gmmParams.sigma(:, k) = cfgFilters.gmm.sigmas(:);

    [xEst,PEst,residuals,wOut,W] = updateGMM(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, stdObs, cfgFilters.gmm);

    %% EM parameter update (GMM-EM only): new parameters for the next epoch
    if learn
        % E-step: W (satellites x components) comes from updateGMM.
        % Residuals at the updated state and their uncertainty H*P*H'
        [h, H] = observationModel(xEst, satPos, nObsEpoch, clockMatrix, nCons, stdObs);
        r  = y - h;
        sP = sum((H * PEst) .* H, 2);

        % Add this epoch to the running totals (older epochs fade with lambda)
        stats.n = lambda * stats.n + sum(W, 1);
        stats.s = lambda * stats.s + r.' * W;
        stats.q = lambda * stats.q + (r.^2 + sP).' * W;

        % M-step: nominal component fixed, learn weights and outlier mean/std
        nT = stats.n + prior.n;  sT = stats.s + prior.s;  qT = stats.q + prior.q;
        piNew = max(nT / sum(nT), cfgFilters.gmmem.piMin);
        mu2   = max(sT(2) / nT(2), 0);                                  % outlier bias >= 0
        var2  = qT(2)/nT(2) - 2*mu2*sT(2)/nT(2) + mu2^2;                % E[(r - mu2)^2]
        var2  = max(var2, cfgFilters.gmmem.varMinFactor * cfgFilters.gmm.sigmas(1)^2);

        cfgFilters.gmm.weights   = piNew / sum(piNew);
        cfgFilters.gmm.means(2)  = mu2;
        cfgFilters.gmm.sigmas(2) = sqrt(var2);
    end

    %% Compute errors and NEES

    [errorEst(:, k), errorEstPos(:, k), errorEstVel(:, k)] = computeEstimationErrors( xEst, scenario.truth.x(k, :).', idx);

    [neesFullState(:, k), neesPos(:, k), neesVel(:, k)] = computeNees( errorEst(:, k), PEst, idx);

    %% Store estimated state

    filter.xEst(:, k) = xEst;
    filter.P{k} = PEst;
    filter.residuals(idxValidSat, k) = residuals;
    filter.wOut(idxValidSat, k) = wOut;
    filter.nObsPerEpoch(k) = nObsEpoch;

    %% Set for next iteration
    x = xEst;
    P = PEst;

end

%% Store errors and NEES

filter.errorEst = errorEst;
filter.errorEstPos = errorEstPos;
filter.errorEstVel = errorEstVel;
filter.neesFullState = neesFullState;
filter.neesPos = neesPos;
filter.neesVel = neesVel;

end
