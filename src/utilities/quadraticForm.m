function q = quadraticForm(e,P)
%--------------------------------------------------------------------------
% quadraticForm:         Compute a quadratic form using Cholesky factorization. 
%
%   Inputs:
%       e               - Error vector                 [nState x 1]
%       P               - Estimation error covariance  [nState x nState]
%
%   Outputs:
%       q               - Quadratic form e'*inv(P)*e    [scalar]
%
%--------------------------------------------------------------------------

    P = 0.5*(P+P.');
    [L,p] = chol(P,'lower');

    if p == 0
        y = L\e;
        q = y.'*y;
    else
        reg = 1e-10*max(1,trace(P)/size(P,1));
        q = e.'*((P+reg*eye(size(P)))\e);
    end
end