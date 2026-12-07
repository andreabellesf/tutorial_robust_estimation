function filter = runKF(scenario, sample, cfgFilters, filterName)
%--------------------------------------------------------------------------
% runKF:            Runs one navigation filter using GNSS code pseudorange
%                   observations and stores navigation solution and
%                   estimation results. All filters share the same time loop
%                   (satellite selection, SPP initialization, prediction,
%                   errors and NEES); only the measurement update changes:
%
%                   'EKF'      : updateEKF       (Gaussian noise)
%                   'Huber', 'Tukey', 'Cauchy', 'GemanMcClure', 'Welsch'
%                              : updateRKF       (robust M-estimation)
%                   'CEKF'     : updateCEKF      (RANSAC inliers + EKF)
%                   'VBKF'     : updateVBKF      (variational Bayes, Beta prior)
%                   'GMM'      : updateGMM       (fixed Gaussian mixture)
%                   'GMMEM'    : updateGMMEM     (Gaussian mixture learned online with EM)
%                   'StudentT' : updateStudentT  (Student-t noise, variational Bayes)
%
%   Inputs:
%       scenario        - Contains time vector (.time), GroundTruth data and reference state
%                           vector (.truth), GNSS data (.gnss) [struct]
%       sample          - Individual Monte Carlo realizations (GNSS measurements,
%                           noise, outliers, satellite visibility)
%       cfgFilters      - Configuration parameters for the navigation filters [struct]
%       filterName      - Filter identifier (see list above) [char]
%
%   Outputs:
%       filter          - Contains all filter estimation outputs (position, velocity,
%                           clock offset, state covariance, innovations,
%                           weights...) as well as estimation performance metrics
%                           (error, RMSE, NEES, residuals)  [struct]
%
%--------------------------------------------------------------------------

%% Initialization

% Simulation and state dimensions
nEpochs   = cfgFilters.nEpochs;
nCons     = cfgFilters.nCons;
stdObs    = cfgFilters.stdObs;
nSatTotal = size(scenario.gnss.truePseudorange, 2);

% Validate GNSS measurement dimensions
expectedSize = [nEpochs, nSatTotal];

assert(isequal(size(sample.gnss.pseudorange), expectedSize), 'Pseudorange must be an nEpochs x nSatTotal matrix.');

assert(isequal(size(sample.gnss.satPosX), expectedSize) && ...
       isequal(size(sample.gnss.satPosY), expectedSize) && ...
       isequal(size(sample.gnss.satPosZ), expectedSize), ...
    'Satellite positions must be nEpochs x nSatTotal matrices.');

% Robust loss functions handled by updateRKF
robustLosses = {'Huber', 'Tukey', 'Cauchy', 'GemanMcClure', 'Welsch'};
isRobust     = any(strcmp(filterName, robustLosses));

% State indexing and dimensions
[idx, nState] = stateIndex(cfgFilters.nCons);

% Preallocate filter outputs
filter.xEst      = nan(nState, nEpochs);
filter.P         = cell(1, nEpochs);
filter.idx       = idx;
filter.residuals = nan(nSatTotal, nEpochs);

% Filter-specific outputs
switch filterName
    case {'VBKF', 'StudentT'}
        filter.weights = nan(nSatTotal, nEpochs);  % per-satellite weights
    case {'GMM', 'GMMEM'}
        filter.wOut = nan(nSatTotal, nEpochs);     % posterior outlier probability per satellite
        filter.gmmParams.pi    = nan(2, nEpochs);  % mixture parameters used at each epoch
        filter.gmmParams.mu    = nan(2, nEpochs);
        filter.gmmParams.sigma = nan(2, nEpochs);
    otherwise
        if isRobust
            filter.weights = nan(nSatTotal, nEpochs);
        end
end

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

% Online EM state (GMM-EM only): mixture parameters and running statistics
if strcmp(filterName, 'GMMEM')
    emState = initGMMEM(cfgFilters.gmmem);
end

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
        [posSPP, clkSPP, ~, ~, ~, ~] = MultiGNSS_Snapshot( y, satPos, 'nCons', nCons, 'clkMatrix', clockMatrix);
        x(idx.pos) = posSPP;
        x(idx.clk) = clkSPP;
    end

    %% Prediction step

    [xPred,PPred] = predict(x, P, F, Q);

    %% Update step (the only filter-specific part)

    switch filterName

        case 'EKF'
            [xEst,PEst,residuals] = updateEKF(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, stdObs);

        case 'CEKF'
            [xEst,PEst,residuals] = updateCEKF(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, stdObs, cfgFilters.cekf);

        case 'VBKF'
            [xEst,PEst,residuals,info] = updateVBKF(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, stdObs, cfgFilters.vbkf);
            filter.weights(idxValidSat, k) = info.weights;
            filter.iterations(k) = info.iterations;

        case 'GMM'
            filter = storeGmmParams(filter, cfgFilters.gmm, k);
            [xEst,PEst,residuals,wOut] = updateGMM(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, stdObs, cfgFilters.gmm);
            filter.wOut(idxValidSat, k) = wOut;

        case 'GMMEM'
            filter = storeGmmParams(filter, emState.gmm, k);
            [xEst,PEst,residuals,wOut,emState] = updateGMMEM(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, stdObs, cfgFilters.gmmem, emState);
            filter.wOut(idxValidSat, k) = wOut;

        case 'StudentT'
            [xEst,PEst,residuals,w] = updateStudentT(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, stdObs, cfgFilters.studentt);
            filter.weights(idxValidSat, k) = w;

        otherwise
            if isRobust
                [xEst,PEst,info,residuals] = updateRKF(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, stdObs, filterName, cfgFilters.rkf);
                filter.weights(idxValidSat, k) = info.weights;
                filter.iterations(k) = info.iterations;
            else
                error('Unknown filter: %s', filterName);
            end
    end

    %% Compute errors and NEES

    [errorEst(:, k), errorEstPos(:, k), errorEstVel(:, k)] = computeEstimationErrors( xEst, scenario.truth.x(k, :).', idx);

    [neesFullState(:, k), neesPos(:, k), neesVel(:, k)] = computeNees( errorEst(:, k), PEst, idx);

    %% Store estimated state

    filter.xEst(:, k) = xEst;
    filter.P{k} = PEst;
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


function filter = storeGmmParams(filter, gmm, k)
% Store the mixture parameters used by the GMM update at epoch k
filter.gmmParams.pi(:, k)    = gmm.weights(:);
filter.gmmParams.mu(:, k)    = gmm.means(:);
filter.gmmParams.sigma(:, k) = gmm.sigmas(:);
end
