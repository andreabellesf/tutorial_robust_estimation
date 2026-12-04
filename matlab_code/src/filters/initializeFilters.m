function cfgFilters = initializeFilters(scenario, cfgFilters)
% initializeFilters:    Generate a common initial state realization for all
%                       navigation filters.
%
% Inputs:
%   scenario   - Scenario structure containing the ground truth states
%   cfgFilters - Navigation filter configuration structure
%
% Outputs:
%   cfgFilters - Filter configuration with initialized state estimates
%
% Notes:
%   Initial state perturbations are generated according to the specified
%   initial state uncertainties.

%% Initial state realization

if cfgFilters.initialTrueState

    % Extract initial ground truth states
    truePosition = scenario.truth.position(1,:);
    trueVelocity = scenario.truth.velocity(1,:);
    
    % Generate perturbed initial position and velocity
    cfgFilters.initialPosition = truePosition(:) + cfgFilters.initPosSigma*randn(3,1);
    
    cfgFilters.initialVelocity = trueVelocity(:) + cfgFilters.initVelSigma*randn(3,1);

else

    % Generate perturbed initial position and velocity
    cfgFilters.initialPosition = cfgFilters.initialPosition(:) + cfgFilters.initPosSigma*randn(3,1);
    
    cfgFilters.initialVelocity = cfgFilters.initialVelocity(:) + cfgFilters.initVelSigma*randn(3,1);

end

% Initialize constellation-specific clock offsets
cfgFilters.initialClkOffset = zeros(cfgFilters.nCons,1);

end