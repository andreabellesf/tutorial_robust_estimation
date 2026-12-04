function [x, P, residuals, w] = updateStudentT(xPred, PPred, y, satPos, nObs, clkMatrix, cfg)

    % Student-t parameters assumed by the filter (cfg.filters.studentt)
    nu     = cfg.filters.studentt.nu;        % degrees of freedom
    sigma2 = cfg.filters.studentt.sigma^2;   % squared scale [m^2]

    y = y(:);
    nx = length(xPred);
    I = eye(nx);

    % Linearize once at the prediction (as in the EKF)
    [hxPred, H] = observationModel(xPred, satPos, nObs, clkMatrix, cfg);
    residuals = y - hxPred;

    % Start from the plain EKF update (all weights = 1)
    w = ones(nObs, 1);
    [x, P] = kfStep(w);

    for it = 1:cfg.filters.studentt.maxIter

        % lambda-step: weight of each satellite = E[lambda_i], from its
        % residual at the current estimate plus the uncertainty H*P*H'
        r  = y - observationModel(x, satPos, nObs, clkMatrix, cfg);
        sP = sum((H * P) .* H, 2);
        wNew = (nu + 1) ./ (nu + (r.^2 + sP) / sigma2);

        % x-step: KF update with R = diag(sigma^2 ./ w)
        [x, P] = kfStep(wNew);

        % Stop when the weights no longer change
        converged = max(abs(wNew - w)) < cfg.filters.studentt.weightTol;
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
