function [x, P, residuals, wOut, W] = updateGMM(xPred, PPred, y, satPos, nObs, clkMatrix, cfg)

    % Mixture parameters assumed by the filter (cfg.filters.gmm)
    piK  = cfg.filters.gmm.weights(:).';       % component weights
    muK  = cfg.filters.gmm.means(:).';         % component means [m]
    varK = (cfg.filters.gmm.sigmas(:).').^2;   % component variances [m^2]

    y = y(:);
    x = xPred(:);
    P = PPred;

    % Innovations w.r.t. the prediction (for diagnostics, as in the EKF)
    hxPred = observationModel(xPred, satPos, nObs, clkMatrix, cfg);
    residuals = y - hxPred;

    wOut = zeros(nObs, 1);
    K = numel(piK);
    W = zeros(nObs, K);        % component probabilities of each satellite, only
                               % used by GMM-EM (runGMMKF) to learn the parameters
    nx = numel(x);

    for i = 1:nObs

        % 1. Linearize satellite i at the current estimate
        [hi, Hi] = observationModel(x, satPos(i, :), 1, clkMatrix(i, :), cfg);
        nu = y(i) - hi;
        s  = Hi * P * Hi';
        PHt = P * Hi';

        % 2-3. Per-component update and log-weights
        xj = zeros(nx, K);
        Pj = zeros(nx, nx, K);
        logw = -inf(1, K);
        for j = 1:K                              % j = 1 nominal, j = 2 outlier
            Sj = s + varK(j);                    % innovation variance under hypothesis j
            Kj = PHt / Sj;                       % gain under hypothesis j
            xj(:, j)    = x + Kj * (nu - muK(j));  % state if hypothesis j is true
            Pj(:, :, j) = P - Kj * Sj * Kj';       % covariance if hypothesis j is true
            if piK(j) > 0                        % log(prior x likelihood) of hypothesis j
                logw(j) = log(piK(j)) - 0.5*log(2*pi*Sj) - 0.5*(nu - muK(j))^2 / Sj;
            end
        end

        % Normalize in the log domain (avoids underflow for large outliers)
        w = exp(logw - max(logw));
        w = w / sum(w);

        % 4. Collapse (moment matching): replace the K-component mixture by a
        % single Gaussian so that the next satellite starts from one Gaussian
        xNew = xj * w(:);
        PNew = zeros(nx);
        for j = 1:K
            dx = xj(:, j) - xNew;
            PNew = PNew + w(j) * (Pj(:, :, j) + dx * dx');
        end

        x = xNew;
        P = (PNew + PNew') / 2;
        wOut(i) = 1 - w(1);
        W(i, :) = w;
    end

end

