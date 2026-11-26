function [x,P,residuals] = updateEKF(xPred, PPred, y, satPos, nObs, clkMatrix, nCons, stdObs)

    nx = length(xPred);

    % Make sure measurement vector is a column
    y = y(:);

    [hx,H,R] = observationModel(xPred, satPos, nObs, clkMatrix, nCons, stdObs);

    residuals = y - hx;

    S = H * PPred * H' + R;
    K = PPred * H' / S;

    x = xPred + K * residuals;

    I = eye(nx);
    P = (I - K * H) * PPred;

end