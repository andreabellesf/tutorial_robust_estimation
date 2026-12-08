function [estimates, metrics, results, samples] = runMonteCarlo(scenario, cfgMontecarlo, cfgFilters, cfgNoise)
%--------------------------------------------------------------------------
% runMonteCarlo:    Runs Monte-Carlo simulations and stores navigation
%                   solution and estimation results from all navigation filters
%                   enabled for each MC run. 
%
%   Inputs:
%       scenario        - Contains time vector (.time), GroundTruth data and reference state 
%                           vector (.truth), GNSS data (.gnss) [struct]
%       cfgMontecarlo   - Configuration parameters for the Monte-Carlo simulation [struct]
%       cfgFilters      - Configuration parameters for the navigation filters [struct]
%       cfgNoise        - Contains configuration parameters for the nominal
%                           noise model and contaimnated one (outliers profile) [struct]
%
%   Outputs:
%       estimates       - Filter estimation outputs (Position, velocity, 
%                           clock offset) for all MC runs [struct]
%       metrics         - Estimation performance (Error, RMSE, NEES,
%                           residuals) for all MC runs [struct]
%       results         - All filter estimation outputs (Position, velocity, 
%                           clock offset, state covariance, innovations,
%                           weights...) for all MC runs, cell array [1 x nRuns]
%       samples         - Individual Monte Carlo realizations (GNSS measurements, 
%                           noise, outliers, satellite visibility) for all MC runs, cell array [1 x nRuns]
%
%--------------------------------------------------------------------------

%% Initialization

% Simulation and state dimensions
nRuns     = cfgMontecarlo.numRuns;
nFilters  = numel(cfgFilters.enabled);
nEpochs   = cfgFilters.nEpochs;
nSatTotal = size(scenario.gnss.truePseudorange, 2);
nCons     = cfgFilters.nCons;
[~, nState] = stateIndex(nCons);

% Initialize data containers
metrics   = struct();
estimates = struct();
samples   = cell(1, nRuns);
results   = cell(1, nRuns);

% Preallocate run-specific estimation metrics
% Dimension order: [filter x component (if applicable) x epoch x run]
metrics.estimationError     = nan(nFilters, nState, nEpochs, nRuns);
metrics.neesFullState       = nan(nFilters, nEpochs, nRuns);
metrics.neesPos             = nan(nFilters, nEpochs, nRuns);
metrics.neesVel             = nan(nFilters, nEpochs, nRuns);
metrics.residuals           = nan(nFilters, nSatTotal, nEpochs, nRuns);

% Preallocate Monte Carlo execution times
mcElapsed = zeros(nRuns,1);

%% Run Monte-Carlo simulation

totalTimer = tic;

for iRun = 1:nRuns
    mcTimer = tic;

    % Reproducible seed for this realization
    rng(cfgMontecarlo.baseSeed + iRun);

    %% Inject outliers / faults into GNSS measurements
    
    % Generate realization-specific measurements
    sample = generateNoise( scenario, nEpochs, cfgNoise);

    %% Generate common filter initialization
    
    cfgFiltersRun = initializeFilters(scenario, cfgFilters);

    %% Run all enabled filters
    
    [estimatesFilters, metricsFilters, resultsFilters] = runFilters(scenario, sample, cfgFiltersRun);

    %% Monte-Carlo timing parameters
   
    % Elapsed time for this Monte-Carlo realization
    mcElapsed(iRun) = toc(mcTimer);

    if cfgMontecarlo.showProgress
        fprintf('Monte Carlo run %d / %d | elapsed: %.3f s\n', iRun, nRuns, mcElapsed(iRun));
    end

    %% Store Monte Carlo run outputs

    % Navigation solution estimates
    estimates.posEst(:, :, :, iRun) = estimatesFilters.posEst;
    estimates.velEst(:, :, :, iRun) = estimatesFilters.velEst;
    estimates.clkEst(:, :, :, iRun) = estimatesFilters.clkEst;

    % Estimation performance metrics
    metrics.estimationError(:, :, :, iRun) = metricsFilters.estimationError;
    metrics.neesFullState(:, :, iRun)      = metricsFilters.neesFullState;
    metrics.neesPos(:, :, iRun)            = metricsFilters.neesPos;
    metrics.neesVel(:, :, iRun)            = metricsFilters.neesVel;
    metrics.residuals(:, :, :, iRun)       = metricsFilters.residuals;

    % Filter-specific results
    results{iRun} = resultsFilters;

    % GNSS measurement realization
    samples{iRun} = sample;
    
end

%% Summary Monte-Carlo simulation

% Elapsed time for the complete Monte-Carlo simulation
totalElapsed = toc(totalTimer);

fprintf('\nMonte-Carlo timing summary\n');
fprintf('--------------------------\n');
fprintf('Number of runs:       %d\n',nRuns);
fprintf('Total elapsed time:   %s\n',formatElapsedTime(totalElapsed));
fprintf('Mean time per run:    %.3f s\n',mean(mcElapsed));

end