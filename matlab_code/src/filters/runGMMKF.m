function filter = runGMMKF(trial, scenario, cfg, learn)
% Kalman filter with GMM pseudorange noise: sequential per-satellite
% Gaussian-sum update with moment-matching collapse (see updateGMM.m)
% With learn = false (GMM-KF), the mixture parameters stay fixed at the
% values in cfg.filters.gmm. With learn = true (GMM-EM-KF), the filter starts
% from cfg.filters.gmmem.init and keeps learning the parameters with EM.

n = cfg.simulation.nEpochs;
nCons = cfg.simulation.nCons;
nSat = scenario.gnss.nSatellites;

%% Check dimensions
if ~isequal(size(trial.gnss.pseudorange, 2), n)
    error('pseudorange must be an nObs x nEpochs matrix.');
end

if ~isequal(size(trial.gnss.satellitePosition, 2), 3)
    error('satellitePosition must be an nObs x 3 matrix.');
end

%% State indexing and variable initialization
[idx, nx] = stateIndex(nCons);

x = zeros(nx, 1);
P = zeros(nx);

filter.xEst = zeros(nx,n);
filter.P = cell(1,n);
filter.idx = idx;
filter.wOut = nan(nSat, n);     % posterior outlier probability per satellite
errorEst = zeros(nx,n);
errorEstPos = zeros(3,n);
errorEstVel = zeros(3,n);
neesFullState = zeros(1,n);
neesPos = zeros(1,n);
neesVel = zeros(1,n);

%% Initialization state
% Initial mean of the state
x(idx.pos) = cfg.filters.initialPosition;
x(idx.vel) = cfg.filters.initialVelocity;
x(idx.clk) = zeros(nCons,1);

% Initial covariance matrix
P(idx.pos,idx.pos) = cfg.filters.initPosSigma^2 * eye(3);
P(idx.vel,idx.vel) = cfg.filters.initVelSigma^2 * eye(3);
P(idx.clk,idx.clk) = cfg.filters.initClkSigma^2 * eye(nCons);


%% Dynamic model
[F, Q] = dynamicModel(cfg.simulation.dt, cfg);

%% Online EM for the mixture parameters (GMM-EM only)
if learn
    cfg.filters.gmm = cfg.filters.gmmem.init;        % start from the neutral design
    lambda = cfg.filters.gmmem.forgetting;

    % Running totals of the data: weighted count, sum and sum of squares
    stats.n = [0 0];  stats.s = [0 0];  stats.q = [0 0];

    % Prior: the starting values count as priorStrength measurements
    piK = cfg.filters.gmm.weights;  muK = cfg.filters.gmm.means;  varK = cfg.filters.gmm.sigmas.^2;
    prior.n = cfg.filters.gmmem.priorStrength * piK;
    prior.s = prior.n .* muK;
    prior.q = prior.n .* (varK + muK.^2);
end
filter.gmmParams.pi    = nan(2, n);   % mixture parameters used at each epoch
filter.gmmParams.mu    = nan(2, n);
filter.gmmParams.sigma = nan(2, n);

%% Time loop
for k = 1:n

    %% Select valid satellite positions and GNSS measurement for current epoch k

    pseudorangeEpoch  = trial.gnss.pseudorange(:,k);
    [idxValidSat,~,nObsPerEpoch] = makeSvIndexEpoch(trial.gnss.satellitePosition, ...
                                                        pseudorangeEpoch);
    clockMatrix = trial.gnss.satelliteIdx(idxValidSat, :);
    satPos = trial.gnss.satellitePosition(idxValidSat,:);
    pseudorange = pseudorangeEpoch(idxValidSat);

    y = pseudorange(:);

    %% Prediction step

    [xPred,PPred] = predict(x, P, F, Q);

    %% Update step (GMM noise)

    filter.gmmParams.pi(:, k)    = cfg.filters.gmm.weights(:);
    filter.gmmParams.mu(:, k)    = cfg.filters.gmm.means(:);
    filter.gmmParams.sigma(:, k) = cfg.filters.gmm.sigmas(:);

    [xEst,PEst,residuals,wOut,W] = updateGMM(xPred, PPred, y, satPos, nObsPerEpoch, clockMatrix, cfg);

    %% EM parameter update (GMM-EM only): new parameters for the next epoch
    if learn
        % E-step: W (satellites x components) comes from updateGMM.
        % Residuals at the updated state and their uncertainty H*P*H'
        [h, H] = observationModel(xEst, satPos, nObsPerEpoch, clockMatrix, cfg);
        r  = y - h;
        sP = sum((H * PEst) .* H, 2);

        % Add this epoch to the running totals (older epochs fade with lambda)
        stats.n = lambda * stats.n + sum(W, 1);
        stats.s = lambda * stats.s + r.' * W;
        stats.q = lambda * stats.q + (r.^2 + sP).' * W;

        % M-step: nominal component fixed, learn weights and outlier mean/std
        nT = stats.n + prior.n;  sT = stats.s + prior.s;  qT = stats.q + prior.q;
        piNew = max(nT / sum(nT), cfg.filters.gmmem.piMin);
        mu2   = max(sT(2) / nT(2), 0);                                  % outlier bias >= 0
        var2  = qT(2)/nT(2) - 2*mu2*sT(2)/nT(2) + mu2^2;                % E[(r - mu2)^2]
        var2  = max(var2, cfg.filters.gmmem.varMinFactor * cfg.filters.gmm.sigmas(1)^2);

        cfg.filters.gmm.weights   = piNew / sum(piNew);
        cfg.filters.gmm.means(2)  = mu2;
        cfg.filters.gmm.sigmas(2) = sqrt(var2);
    end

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
    filter.residuals(:, k) = residuals;
    filter.wOut(idxValidSat, k) = wOut;
    filter.nObsPerEpoch(k) = nObsPerEpoch;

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
