function [estimates, metrics, results]  = runFilters(scenario, sample, cfgFilters)
%--------------------------------------------------------------------------
% runFilters:       Runs Monte-Carlo simulations and stores navigation
%                   solution and estimation results from all navigation filters
%                   enabled for each MC run. 
%
%   Inputs:
%       scenario        - Contains time vector (.time), GroundTruth data and reference state 
%                           vector (.truth), GNSS data (.gnss) [struct]
%       sample          - Individual Monte Carlo realizations (GNSS measurements, 
%                           noise, outliers, satellite visibility)
%       cfgFilters      - Configuration parameters for the navigation filters [struct]
%                           noise model and contaimnated one (outliers profile) [struct]
%
%   Outputs:
%       estimates       - Filter estimation outputs (Position, velocity, 
%                           clock offset) for all filters enabled [struct]
%       metrics         - Estimation performance (Error, RMSE, NEES,
%                           residuals) for all filters enabled [struct]
%       results         - All filter estimation outputs (Position, velocity, 
%                           clock offset, state covariance, innovations,
%                           weights...) for all filters enabled [struct]
%
%--------------------------------------------------------------------------

%% Initialization

% Simulation and state dimensions
nFilters  = numel(cfgFilters.enabled);
nEpochs   = cfgFilters.nEpochs;
nCons     = cfgFilters.nCons;
nSatTotal = size(scenario.gnss.truePseudorange, 2);
[idx, nState] = stateIndex(nCons);

% Initialize data containers
metrics   = struct();
estimates = struct();
results   = struct();

% Preallocate navigation solution estimates
estimates.posEst = nan(nFilters, numel(idx.pos), nEpochs);
estimates.velEst = nan(nFilters, numel(idx.vel), nEpochs);
estimates.clkEst = nan(nFilters, numel(idx.clk), nEpochs);

% Preallocate estimation performance metrics
metrics.estimationError = nan(nFilters, nState, nEpochs);
metrics.neesFullState   = nan(nFilters, nEpochs);
metrics.neesPos         = nan(nFilters, nEpochs);
metrics.neesVel         = nan(nFilters, nEpochs);
metrics.residuals       = nan(nFilters, nSatTotal, nEpochs);

%% Run enabled navigation filters

for m = 1:nFilters

    filtername = cfgFilters.enabled{m};

    % Run the filter: common time loop, filter-specific update (see runKF.m)
    fprintf('\nRunning %s...\n', cfgFilters.names{m});

    results.(filtername) = runKF( scenario, sample, cfgFilters, filtername);

    %% Store filter outputs

    % Navigation solution estimates
    estimates.posEst(m,:,:) = results.(filtername).xEst(idx.pos,:);
    estimates.velEst(m,:,:) = results.(filtername).xEst(idx.vel,:);
    estimates.clkEst(m,:,:) = results.(filtername).xEst(idx.clk,:);

    % Estimation performance metrics
    metrics.estimationError(m,:,:) = results.(filtername).errorEst;
    metrics.neesFullState(m,:)     = results.(filtername).neesFullState;
    metrics.neesPos(m,:)           = results.(filtername).neesPos;
    metrics.neesVel(m,:)           = results.(filtername).neesVel;
    metrics.residuals(m,:,:)       = results.(filtername).residuals;

end

end