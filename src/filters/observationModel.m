function [hx,H,R] = observationModel(x, satPos, nObs, clkMatrix, nCons, stdObs)
%--------------------------------------------------------------------------
% observationModel:     Kalman filter update: Correct the predicted state estimate 
%                       and covariance using measurements. 
%
%   Inputs:
%       x                   - Predicted state estimate       [nState x 1]
%       satPos              - Satellite positions            [nState x nState]
%       nObs                - Number of observations         [1 x 1] (double)
%       clkMatrix           - Clock matrix indicating the corresponding GNSS 
%                               constellation for each observation [nState x nCons]
%       nCons               - Number of constellations available [1 x 1] (double)
%       stdObs              - GNSS code measurement noise STD [1 x 1] (double)


%   Outputs:
%       hx                  - Predicted measurement vector   [nObs x 1]
%       H                   - Measurement matrix             [nObs x nState]
%       R                   - Measurement noise covariance   [nObs x nObs]
%
%--------------------------------------------------------------------------

%% Initialization

% State indexing and dimensions
[idx, nState] = stateIndex(nCons);

% Preallocate measurement Jacobian
H = zeros(nObs,nState);

%% Nonlinear measurement model and Jacobian

% Extract receiver position
pos = x(idx.pos);

% Compute satellite-to-receiver displacement vectors and geometric ranges
delta    = pos.' - satPos;
distance = sqrt(sum(delta.^2,2));

% Validate geometric ranges
assert(all(isfinite(distance) & distance > 0), 'Invalid geometric ranges.');

% Compute constellation-specific clock offsets
clkOff = double(clkMatrix) * x(idx.clk);

% Compute predicted pseudorange measurements
hx = distance + clkOff;

% Construct measurement Jacobian
H(:,idx.pos) = delta ./ distance;
H(:,idx.vel) = zeros(nObs,numel(idx.vel));
H(:,idx.clk) = double(clkMatrix);

%% Measurement noise covariance

% Assume independent observations with identical noise variance
R = stdObs^2 * eye(nObs);

end