function [x, P] = initializeState(cfgFilters)
%INITIALIZESTATE Construct the initial state estimate and covariance.
%
% Inputs:
%   cfgFilters - Navigation filter configuration structure
%
% Outputs:
%   x          - Initial state estimate    [nState x 1]
%   P          - Initial state covariance  [nState x nState]

%% State indexing and dimensions

[idx, nState] = stateIndex(cfgFilters.nCons);

%% Initial state mean

x = zeros(nState,1);

x(idx.pos) = cfgFilters.initialPosition;
x(idx.vel) = cfgFilters.initialVelocity;
x(idx.clk) = cfgFilters.initialClkOffset;

%% Initial state covariance

P = zeros(nState);

P(idx.pos,idx.pos) = cfgFilters.initPosSigma^2 * eye(numel(idx.pos));
P(idx.vel,idx.vel) = cfgFilters.initVelSigma^2 * eye(numel(idx.vel));
P(idx.clk,idx.clk) = cfgFilters.initClkSigma^2 * eye(numel(idx.clk));

end