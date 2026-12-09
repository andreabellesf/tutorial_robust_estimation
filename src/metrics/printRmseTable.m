function printRmseTable(metrics, cfg)
%--------------------------------------------------------------------------
% printRmseTable:   Print a table of 3D position RMSE and position ANEES
%                   per filter in the command window.
%
%   RMSE  = sqrt(mean over epochs of metrics.position.rmse.^2), i.e. the 3D
%           position error averaged over Monte Carlo runs and epochs [m].
%   ANEES = mean over epochs of metrics.nees.position.nanees, i.e. the
%           position NEES averaged over Monte Carlo runs and epochs and
%           divided by 3 (ideal value: 1).
%   If outliers are simulated, both are also given inside / outside the
%   outlier windows (cfg.noisemodel.outliers.times).
%
%   Inputs:
%       metrics     - Output of computeMetrics [struct]
%       cfg         - Configuration structure [struct]
%--------------------------------------------------------------------------

names = cfg.filters.names;
nFilters = numel(names);
rmse  = reshape(metrics.position.rmse, nFilters, []);          % [nFilters x nEpochs]
anees = reshape(metrics.nees.position.nanees, nFilters, []);   % [nFilters x nEpochs]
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
avg = @(x) mean(x, 2, 'omitnan');

fprintf('\n3D position RMSE [m] and position ANEES (ideal 1), %d MC runs\n', cfg.montecarlo.numRuns);
if showWin
    fprintf('%-14s | %-26s | %-26s\n', '', 'RMSE [m]', 'ANEES');
    fprintf('%-14s | %6s %10s %8s | %6s %10s %8s\n', 'Filter', 'All', 'In windows', 'Outside', 'All', 'In windows', 'Outside');
    for k = 1:nFilters
        fprintf('%-14s | %6.2f %10.2f %8.2f | %6.2f %10.2f %8.2f\n', names{k}, ...
            rms(rmse(k,:)), rms(rmse(k,inWin)), rms(rmse(k,~inWin)), ...
            avg(anees(k,:)), avg(anees(k,inWin)), avg(anees(k,~inWin)));
    end
else
    fprintf('%-14s | %8s | %6s\n', 'Filter', 'RMSE [m]', 'ANEES');
    for k = 1:nFilters
        fprintf('%-14s | %8.2f | %6.2f\n', names{k}, rms(rmse(k,:)), avg(anees(k,:)));
    end
end
fprintf('\n');

end
