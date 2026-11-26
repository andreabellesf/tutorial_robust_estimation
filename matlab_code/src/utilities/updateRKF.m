function [xPost,PPost,info,residuals] = updateRKF(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs, filtername, cfgRkf)

    [idx, nx] = stateIndex(nCons);    

    % Make sure measurement vector is a column
    y = y(:);

    [~,~,R] = observationModel(xPred, satPos, nObs, clkMatrix, nCons, stdObs);

    [L,~] = chol(R,'lower');

    % Prior information matrix
    Yminus = PPred \ eye(nx);

    % Initialization
    W = eye(nObs);
    w = diag(W);

    xIter = xPred;
    errorState = zeros(nx,1);

    % Robust EKF loop
    for it = 1:cfgRkf.maxIter

        [h,H,~] = observationModel(xIter, satPos, nObs, clkMatrix, nCons, stdObs);
        
        residuals = y - h;

        newRminus = L.' \ W / L;

        HtRminus = H.' * newRminus;
        HtRminusH = HtRminus * H;

        yplus = HtRminus * residuals + HtRminusH * errorState;
        Yplus = Yminus + HtRminusH;

        errorState = ( Yplus\yplus);

        xNew = xPred + errorState;

        u = L \ residuals;

        w = robustWeights(u,filtername,cfgRkf);
        w = w(:);
        W = diag(w);

        % Convergence
        dxConv = norm(xNew-xIter);                     
        
        xIter = xNew;

        if dxConv < cfgRkf.stateTol 
            break
        end

    end

    % Final state
    xPost = xIter;
    PPost = Yplus \ eye(nx);

    % Information output
    info.iterations   = it;
    info.weights      = w;

end