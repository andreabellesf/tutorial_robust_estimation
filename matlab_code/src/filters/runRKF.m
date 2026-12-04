function filter = runRKF(scenario, sample, cfgFilters, robustLossFunction)
%--------------------------------------------------------------------------
% runRKF:               Runs a M-estimation robust EKF (R-EKF) employing a robust loss function 
%                       according to 'robustLossName' for outlier mitigation using GNSS code pseudorange 
%                       observations and stores navigation solution and estimation results. 
%                       'robustLossFunction' is given by the filter name in the config. By default the 
%                       tuning parameter c is tuned for 95\% efficiency w.r.t. 
%                       the Gaussian model)
%
%   Inputs:
%       scenario        - Contains time vector (.time), GroundTruth data and reference state 
%                           vector (.truth), GNSS data (.gnss) [struct]
%       sample          - Individual Monte Carlo realizations (GNSS measurements, 
%                           noise, outliers, satellite visibility)
%       cfgFilters      - Configuration parameters for the navigation filters [struct]
%                           noise model and contaimnated one (outliers profile) [struct]
%       robustLossFunction  - Name of the robust loss function used by the filter
%                           (e.g., 'Huber', 'Tukey', 'Cauchy').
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
filter.weights = nan(nSatTotal, nEpochs);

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

    %% Update step

    [xEst,PEst,info,residuals] = updateRKF(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, stdObs, robustLossFunction, cfgFilters.rkf );

    %% Compute errors and NEES

    [errorEst(:, k), errorEstPos(:, k), errorEstVel(:, k)] = computeEstimationErrors( xEst, scenario.truth.x(k, :).', idx);

    [neesFullState(:, k), neesPos(:, k), neesVel(:, k)] = computeNees( errorEst(:, k), PEst, idx);

    %% Store estimated state

    filter.xEst(:, k) = xEst;
    filter.P{k} = PEst;
    filter.weights(idxValidSat, k) = info.weights;
    filter.iterations(k) = info.iterations;
    filter.residuals(idxValidSat, k) = residuals;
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