function [F, Q] = dynamicModel(nCons, trajectoryType, dt, accSigma, clkSigma)
%--------------------------------------------------------------------------
% dynamicModel:         Construct the state transition and process noise covariance
%                       matrices for the specified trajectory model.
%
%   Inputs:
%       nCons               - Number of constellations available [1 x 1] (double)
%       trajectoryType      - Type of dynamic model (e.g., 'constant_velocity', 'constant_acc')
%       dt                  - Time interval between epochs        [s]
%       accSigma            - Motion process noise standard deviation
%       clkSigma            - Clock process noise standard deviation


%   Outputs:
%       F                   - State transition matrix             [nState x nState]
%       Q                   - Discrete-time process noise covariance [nState x nState]
%
%--------------------------------------------------------------------------

% State indexing
[~, nState] = stateIndex(nCons);

% Dynamic model and process noise
F = eye(nState);

switch trajectoryType
    case 'constant_velocity'
        
        F = [eye(3), dt*eye(3), zeros(3,nCons);
            zeros(3), eye(3), zeros(3,nCons);
            zeros(nCons, 3), zeros(nCons, 3), eye(nCons)];

        Fq = [0.5*dt^2*eye(3), zeros(3,nCons);                     
            dt*eye(3), zeros(3, nCons);
            zeros(nCons, 3), dt*eye(nCons)];

        Qw = blkdiag( diag(accSigma(:).^2), clkSigma^2*eye(nCons));

        Q = Fq * Qw * Fq.';

end

end
