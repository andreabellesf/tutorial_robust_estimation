function [estimation, results]  = runFilters(trial, scenario, cfg)

nFilters = numel(cfg.filters.enabled);
nEpochs = cfg.filters.nEpochs;
nCons = cfg.filters.nCons;
nSatTotal = size(scenario.gnss.truePseudorange, 2); 
[~, nState] = stateIndex(nCons);

results = struct();

results.estimationError = nan(nFilters, nState, nEpochs);
results.neesFullState = nan(nFilters, nEpochs);
results.neesPos = nan(nFilters, nEpochs);
results.neesVel = nan(nFilters, nEpochs);
results.residuals = nan(nFilters, nSatTotal, nEpochs);

for m = 1:nFilters

    filtername = cfg.filters.enabled{m};

    switch filtername

        case 'EKF'

            fprintf('\nRunning EKF...\n');

            estimation.(filtername) = runEKF( trial, scenario, cfg);

        case 'Huber'

            fprintf('\nRunning R-KF (Huber)...\n');

            estimation.(filtername) = runRKF( trial, scenario, cfg, filtername);

        case 'CEKF'

            fprintf('\nRunning Consensus-EKF...\n');

            estimation.(filtername) = runConsensusEKF( trial, scenario, cfg);

        case 'VBKF'

            fprintf('\nRunning VB-EKF...\n');

            estimation.(filtername) = runVBKF( trial, scenario, cfg);

        otherwise

            error('Unknown filter: %s', filtername);

    end

    %% Store helping variables
    
    results.estimationError(m,:,:) = estimation.(filtername).errorEst;
    results.neesFullState(m,:) = estimation.(filtername).neesFullState;
    results.neesPos(m,:) = estimation.(filtername).neesPos;
    results.neesVel(m,:) = estimation.(filtername).neesVel;
    results.residuals(m,:,:) = estimation.(filtername).residuals;


end

end