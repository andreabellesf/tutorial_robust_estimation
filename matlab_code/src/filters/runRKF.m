function filter = runRKF(trial, scenario, cfg, filtername)
% Conventional EKF using GNSS pseudorange observations

n = cfg.filters.nEpochs;
nCons = cfg.filters.nCons;
nSatTotal = size(scenario.gnss.truePseudorange, 2);

%% Check dimensions
if ~isequal(size(trial.gnss.pseudorange, 1), n)
    error('pseudorange must be an nEpochs x nSatTotal matrix.');
end

if ~isequal(size(trial.gnss.satPosX, 1), n) && ...
        ~isequal(size(trial.gnss.satPosY, 1), n) && ...
        ~isequal(size(trial.gnss.satPosZ, 1), n) 
    error('satellitePosition must be an nEpochs x nSatTotal matrix.');
end

%% State indexing and variable initialization
[idx, nx] = stateIndex(nCons);

x = zeros(nx, 1);
P = zeros(nx);

filter.xEst = zeros(nx,n);
filter.P = cell(1,n);
filter.info = cell(1,n);
filter.idx = idx;
filter.residuals = nan(nSatTotal,n);
filter.weights = nan(nSatTotal,n);
errorEst = zeros(nx,n);
errorEstPos = zeros(3,n);
errorEstVel = zeros(3,n);
neesFullState = zeros(1,n);
neesPos = zeros(1,n);
neesVel = zeros(1,n);

%% Initialization state
% Iniial mean of the state
x(idx.pos) = cfg.filters.initialPosition;
x(idx.vel) = cfg.filters.initialVelocity;
x(idx.clk) = cfg.filters.initialClkOffset;

% Initial covariance matrix
P(idx.pos,idx.pos) = cfg.filters.initPosSigma^2 * eye(3);
P(idx.vel,idx.vel) = cfg.filters.initVelSigma^2 * eye(3);
P(idx.clk,idx.clk) = cfg.filters.initClkSigma^2 * eye(nCons);


%% Dynamic model
[F, Q] = dynamicModel(nCons, cfg.filters.trajectory.type, ...
    cfg.simulation.dt, cfg.filters.velSigma, cfg.filters.clkSigma);

%% Time loop
for k = 1:n

    %% Select valid satellite positions and GNSS measurement for current epoch k

    pseudorangeEpoch  = trial.gnss.pseudorange(k,:);
    satPosEpoch = [trial.gnss.satPosX(k,:); trial.gnss.satPosY(k,:); trial.gnss.satPosZ(k,:)];


    [idxValidSat,~,nObsEpoch] = makeSvIndexEpoch(satPosEpoch, pseudorangeEpoch);

    idSatEpoch = trial.gnss.satId(k, idxValidSat);
    clockMatrix = false(nObsEpoch, nCons);
    clockMatrix(:,1) = startsWith(idSatEpoch, 'G');
    clockMatrix(:,2) = startsWith(idSatEpoch, 'E');
    satPos = satPosEpoch(:,idxValidSat).';
    pseudorange = pseudorangeEpoch(idxValidSat);

    y = pseudorange(:);

    %% Init using SPP solution
    if k == 1
        % Get SPP for cross-checking
        [posSPP, clkSPP, ~, ~, ~, ~] = MultiGNSS_Snapshot( ...
            y, satPos, 'clkMatrix', clockMatrix);
        x(idx.pos) = posSPP;
        x(idx.clk) = clkSPP;
    end

    %% Prediction step

    [xPred,PPred] = predict(x, P, F, Q);

    %% Update step

    [xEst,PEst,info,residuals] = updateRKF(xPred, PPred, y, satPos, nObsEpoch, clockMatrix, nCons, cfg.noisemodel.std, filtername, cfg.filters.rkf );

    %% Compute errors and NEES

    [errorEst(:, k), ...
        errorEstPos(:, k), ...
        errorEstVel(:, k)  ...
        ] = computeEstimationErrors( xEst, ...
        scenario.truth.x(:, k),     ...
        idx);

    [neesFullState(:, k), ...
        neesPos(:, k), ...
        neesVel(:, k)  ...
        ] = computeNees( errorEst(:, k), ...
        PEst,     ...
        idx);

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