function [] = plotGmmDiagnostics(scenario, estimatesMC, resultsMC, samplesMC, cfg)
%--------------------------------------------------------------------------
% plotGmmDiagnostics:       Plots estimation performance metrics specific to the GMM filters ('GMM', 'GMMEM'): 
%                               Plot I: parameters learned by GMM-EM vs the simulated (true) ones
%                               Plot J: outlier detection rate and false-alarm rate over time
%
%   Inputs:
%       scenario            - Contains time vector (.time), GroundTruth data and reference state 
%                               vector (.truth), GNSS data (.gnss) [struct]
%       metricsMC           - Filter estimation performance metrics(Error, RMSE, NEES, residuals) for all MC runs [struct]
%       resultsMC           - All filter estimation outputs (Position, velocity, clock offset, state covariance, innovations,
%                               weights...) for all MC runs, cell array [1 x nRuns]
%       cfg                 - All configuration parameters for the navigation filters [struct]

%   Outputs:
%
%--------------------------------------------------------------------------

t = scenario.time(:).';
n = cfg.scenario.nEpochs;
nRuns = numel(estimatesMC);
o = cfg.noisemodel.outliers;

% Same colors as plotMetrics (color of each filter = its position in the list)
% Colors
try
    C = orderedcolors("gem12");
catch
    C = lines(12);
end

setCustomPlottingOptions();

iGMM   = find(strcmp(cfg.filters.enabled, 'GMM'));
iGMMEM = find(strcmp(cfg.filters.enabled, 'GMMEM'));

%% True outliers: which satellite is an outlier at which epoch (per run)
isOut = cell(1, nRuns);
for r = 1:nRuns
    isOut{r} = false(scenario.gnss.nSat(1), n);
    if o.enabled
        for i = 1:size(o.times, 1)
            isOut{r}(samplesMC{r}.gnss.trueMaskOutlier(o.times(i,1):o.times(i,2), :)) = true;
        end
    end
end

%% Results MC -- Plot I: GMM-EM learned parameters vs truth
% Outlier weight, mean and std learned by GMM-EM at each epoch (thin: each
% MC run, bold: median over runs) vs the simulated values (black) and the
% fixed values of GMM-KF (dashed). The median is used so that a single
% unusual run does not distort the summary curve.

if ~isempty(iGMMEM)

    % Truth: outlier fraction, and outlier mean/std inside the windows
    truePi  = mean(cell2mat(cellfun(@(M) mean(M, 1), isOut.', 'UniformOutput', false)), 1);
    trueMu  = nan(1, n);
    trueSig = nan(1, n);
    if o.enabled
        for i = 1:size(o.times, 1)
            trueMu(o.times(i,1):o.times(i,2))  = o.mu(min(i, end));
            trueSig(o.times(i,1):o.times(i,2)) = sqrt(o.alpha(min(i, end))) * cfg.noisemodel.stdObs;
        end
    end

    % Learned values: one row per MC run
    estPi  = cell2mat(cellfun(@(F) F.GMMEM.gmmParams.pi(2,:),    resultsMC.', 'UniformOutput', false));
    estMu  = cell2mat(cellfun(@(F) F.GMMEM.gmmParams.mu(2,:),    resultsMC.', 'UniformOutput', false));
    estSig = cell2mat(cellfun(@(F) F.GMMEM.gmmParams.sigma(2,:), resultsMC.', 'UniformOutput', false));

    est   = {estPi, estMu, estSig};
    truth = {truePi, trueMu, trueSig};
    ylab  = {'Outlier weight $\pi_2$', 'Outlier mean $\mu_2$ [m]', 'Outlier std $\sigma_2$ [m]'};
    fixedIdx = {'weights', 'means', 'sigmas'};
    c = C(iGMMEM, :);

    f = figure('Position', [100 100 800 750]);
    for p = 1:3
        ax = subplot(3, 1, p); hold on; grid on; box on;

        plot(t, est{p}.', '-', 'Color', [c 0.25], 'LineWidth', 0.5, 'HandleVisibility', 'off');
        plot(t, median(est{p}, 1), '-', 'Color', c, 'LineWidth', 2, ...
            'DisplayName', [cfg.filters.names{iGMMEM} ' (median)']);
        plot(t, truth{p}, 'k-', 'LineWidth', 1.5, 'DisplayName', 'True');
        if ~isempty(iGMM)
            fixedVal = cfg.filters.gmm.(fixedIdx{p})(2);
            yline(fixedVal, '--', 'Color', C(iGMM, :), 'LineWidth', 1.5, ...
                'DisplayName', [cfg.filters.names{iGMM} ' (fixed)']);
        end

        xlim([t(1) t(end)]);
        ylabel(ylab{p}, 'Interpreter', 'latex');
        set(gca, 'FontSize', 13, 'TickLabelInterpreter', 'latex');
        if o.enabled
            addFaultPatches(ax, o.times);
        end
        if p == 1
            title(sprintf('GMM-EM: learned vs true outlier parameters (%d runs)', nRuns), ...
                'Interpreter', 'latex');
            legend('show', 'Location', 'northeast', 'Interpreter', 'latex', 'FontSize', 11);
        end
    end
    xlabel('Time [s]', 'Interpreter', 'latex');

    if cfg.plot.saveFigures
        saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_GMM_Parameters', ...
            'printPlotProgress', cfg.save.printPlotProgress, ...
            'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
            'exportPDF', cfg.save.exportPDF, ...
            'saveSVG', cfg.save.saveSVG);
    end
end

%% Results MC -- Plot J: outlier detection and false alarms (w_out > 0.5)
% A satellite is "flagged" when the filter's outlier probability w_out > 0.5.
% At each epoch, averaged over the MC runs:
%   detection    = flagged true outliers / true outliers   (solid, higher is better)
%   false alarms = flagged clean satellites / clean ones   (dotted, lower is better)
% Detection is only defined inside the outlier windows. Both are needed:
% flagging every satellite would give 100% detection but also 100% false alarms.

if o.enabled && (~isempty(iGMM) || ~isempty(iGMMEM))

    f = figure; hold on; grid on; box on;

    for iFilter = [iGMM, iGMMEM]
        name = cfg.filters.enabled{iFilter};
        detected = zeros(1, n);  nTrue  = zeros(1, n);
        falseAl  = zeros(1, n);  nClean = zeros(1, n);
        for r = 1:nRuns
            flagged  = resultsMC{r}.(name).wOut > 0.5;
            detected = detected + sum(flagged & isOut{r}, 1);
            nTrue    = nTrue    + sum(isOut{r}, 1);
            falseAl  = falseAl  + sum(flagged & ~isOut{r}, 1);
            nClean   = nClean   + sum(~isOut{r}, 1);
        end
        detRate = 100 * detected ./ nTrue;      % NaN where there are no outliers
        faRate  = 100 * falseAl  ./ nClean;

        plot(t, detRate, '-', 'Color', C(iFilter,:), 'LineWidth', 2, ...
            'DisplayName', [cfg.filters.names{iFilter} ': outliers detected']);
        plot(t, faRate, ':', 'Color', C(iFilter,:), 'LineWidth', 2, ...
            'DisplayName', [cfg.filters.names{iFilter} ': false alarms']);
    end

    xlim([t(1) t(end)]); ylim([0 105]);
    xlabel('Time [s]', 'Interpreter', 'latex');
    ylabel('Satellites [\%]', 'Interpreter', 'latex');
    title(sprintf('Outlier detection ($w_{out} > 0.5$, %d runs)', nRuns), 'Interpreter', 'latex');
    legend('show', 'Location', 'east', 'Interpreter', 'latex', 'FontSize', 11);
    set(gca, 'FontSize', 15, 'TickLabelInterpreter', 'latex');
    addFaultPatches(gca, o.times);

    if cfg.plot.saveFigures
        saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_GMM_Detection', ...
            'printPlotProgress', cfg.save.printPlotProgress, ...
            'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
            'exportPDF', cfg.save.exportPDF, ...
            'saveSVG', cfg.save.saveSVG);
    end
    
end

end
