function w = robustWeights(u,method,tuningParam)
%--------------------------------------------------------------------------
% robustWeights:    Compute robust weights from normalized residuals.
%
% Inputs:
%   u               - Normalized residuals           [nObs x 1]
%   method          - Name of the robust loss function
%                       (e.g., 'Huber', 'Tukey', 'Cauchy')
%   tuningParam     - Tuning parameter of the robust loss function [scalar]
%
% Outputs:
%   w             - Robust observation weights     [nObs x 1]
%
% Notes:
%   Weights are computed from the corresponding influence function
%   as w(r) = psi(r)/r, where r denotes the normalized residual.
%--------------------------------------------------------------------------

switch method
    case 'Gaussian'
        w = ones(size(u));
    case 'Huber'
        c = tuningParam.cHuber;
        a = abs(u);
        w = ones(size(u));
        ii = a>c;
        w(ii) = c./a(ii);
    case 'Tukey'
        q = u./tuningParam.cTukey;
        w = zeros(size(u));
        ii = abs(q)<1;
        w(ii) = (1-q(ii).^2).^2;
    case 'Cauchy'
        q = u./tuningParam.cCauchy;
        w = 1./(1+q.^2);
    case 'Welsch'
        q = u./tuningParam.cWelsch;
        w = exp(-q.^2);
    case 'GemanMcClure'
        q = u./tuningParam.cGemanMcClure;
        w = 1./(1+q.^2).^2;
    otherwise
        error('Unknown method: %s',method);
end

end