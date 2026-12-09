function printRmseTable(metrics, cfg)
%--------------------------------------------------------------------------
% printRmseTable:   Print a table of 3D position RMSE per filter in the
%                   command window.
%
%   RMSE = sqrt(mean over epochs of metrics.position.rmse.^2), i.e. the 3D
%   position error averaged over Monte Carlo runs and epochs [m].
%   If outliers are simulated, it is also given inside / outside the
%   outlier windows (cfg.noisemodel.outliers.times).
%
%   Inputs:
%       metrics     - Output of computeMetrics [struct]
%       cfg         - Configuration structure [struct]
%--------------------------------------------------------------------------

names = cfg.filters.names;
rmse = reshape(metrics.position.rmse, numel(names), []);    % [nFilters x nEpochs]
nEpochs = size(rmse, 2);

% Outlier windows (only for simulated outliers)
showWin = ~cfg.scenario.enableRealData && cfg.noisemodel.outliers.enabled;
inWin = false(1, nEpochs);
if showWin
    t = cfg.noisemodel.outliers.times;
    for i = 1:size(t, 1)
        inWin(t(i,1):min(t(i,2), nEpochs)) = true;
    end
end

rms = @(x) sqrt(mean(x.^2, 2, 'omitnan'));

fprintf('\n3D position RMSE [m] (%d MC runs)\n', cfg.montecarlo.numRuns);
if showWin
    fprintf('%-14s %10s %12s %10s\n', 'Filter', 'All', 'In windows', 'Outside');
    for k = 1:numel(names)
        fprintf('%-14s %10.2f %12.2f %10.2f\n', names{k}, ...
            rms(rmse(k,:)), rms(rmse(k,inWin)), rms(rmse(k,~inWin)));
    end
else
    fprintf('%-14s %10s\n', 'Filter', 'All');
    for k = 1:numel(names)
        fprintf('%-14s %10.2f\n', names{k}, rms(rmse(k,:)));
    end
end
fprintf('\n');

end
