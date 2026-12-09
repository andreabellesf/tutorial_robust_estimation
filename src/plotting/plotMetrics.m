function [] = plotMetrics(scenario, metrics, cfg)
%--------------------------------------------------------------------------
% plotMetrics:          Plots estimation performance metrics computed for all enabled filters. 
%
%   Inputs:
%       scenario        - Contains time vector (.time), GroundTruth data and reference state 
%                           vector (.truth), GNSS data (.gnss) [struct]
%       metrics         - Estimation performance (Error, RMSE, NEES,
%                           residuals) averaged over MC runs. [nFilters x nState x nEpochs]
%       cfg             - All configuration parameters for the navigation filters [struct]

%   Outputs:
%
%--------------------------------------------------------------------------

%% Plotting options
t = scenario.time;

% Colors
try
    C = orderedcolors("gem12");
catch
    C = lines(12);
end

setCustomPlottingOptions();

%% Results MC -- Plot A: Geographic map of trajectory

f=figure; gx = geoaxes; hold(gx, 'on');

[latGT, lonGT, ~] = ecef2lla(scenario.truth.position);

geoscatter(gx, latGT, lonGT, 30, 'k', 'filled', ...
    'LineWidth', 2, ...
    'DisplayName', 'GT');

for iFilter = 1:metrics.nFilters

    filtername = cfg.filters.names{iFilter};

    [lat, lon, ~] = ecef2lla(squeeze(metrics.posEst(iFilter,:,:)));

    geoscatter(gx, lat, lon, 30, C(iFilter,:), 'filled', ...
        'LineWidth',2, 'DisplayName', filtername);

end

gx.LongitudeLabel.String = 'Longitude [deg]';
gx.LongitudeLabel.Interpreter = 'latex';
gx.LongitudeLabel.FontSize = 15;

gx.LatitudeLabel.String = 'Latitude [deg]';
gx.LatitudeLabel.Interpreter = 'latex';
gx.LatitudeLabel.FontSize = 15;

gx.FontSize = 15;
gx.FontUnits = 'points';
gx.FontWeight = 'normal';
gx.FontName = 'Times New Roman';

gx.TitleFontSizeMultiplier = 1;
gx.LabelFontSizeMultiplier = 1;
gx.TitleFontWeight = 'normal';

gx.Title.Interpreter = 'latex';
gx.Title.FontSize = 15;

legend(gx, 'show','Location','northwest','NumColumns',1,...
    'Interpreter','latex','AutoUpdate','off','FontSize',15);

drawnow;

if cfg.plot.saveFigures
    saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_Trajectory_Map', ...
        'printPlotProgress', cfg.save.printPlotProgress, ...
        'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
        'exportPDF', cfg.save.exportPDF, ...
        'saveSVG', cfg.save.saveSVG);
end

%% Results MC -- Plot B: Estimated position components over time

f=figure; tl = tiledlayout(3,1,'TileSpacing','compact', 'Padding','compact');

labels = {'X [m]', 'Y [m]', 'Z [m]'};

% Top plot: Position X component
ax1 = nexttile(tl); hold(ax1,'on'); grid(ax1,'on'); box(ax1,'on');

plot(t, scenario.truth.position(:, 1), 'k', 'DisplayName', 'GT');
for iFilter = 1:metrics.nFilters

    filtername = cfg.filters.names{iFilter};

    plot(t, squeeze(metrics.posEst(iFilter,1,:)), 'Color', C(iFilter,:), ...
        'DisplayName', filtername);
end

ylabel(ax1,labels{1});
legend(ax1,'show', 'Location','southwest', 'NumColumns',1, 'Interpreter','latex', ...
    'FontSize',15);

% Middle plot: Position Y component
ax2 = nexttile(tl); hold(ax2,'on'); grid(ax2,'on'); box(ax2,'on');

plot(t, scenario.truth.position(:, 2), 'k', 'DisplayName', 'GT');
for iFilter = 1:metrics.nFilters

    filtername = cfg.filters.names{iFilter};

    plot(t, squeeze(metrics.posEst(iFilter,2,:)), 'Color', C(iFilter,:), ...
        'DisplayName', filtername);
end

ylabel(ax2,labels{2});

% Bottom plot: Position Z component
ax3 = nexttile(tl); hold(ax3,'on'); grid(ax3,'on'); box(ax3,'on');

plot(t, scenario.truth.position(:, 3), 'k', 'DisplayName', 'GT');
for iFilter = 1:metrics.nFilters

    filtername = cfg.filters.names{iFilter};

    plot(t, squeeze(metrics.posEst(iFilter,3,:)), 'Color', C(iFilter,:), ...
        'DisplayName', filtername);
end

ylabel(ax3,labels{3});

% Synchronize horizontal axes
linkaxes([ax1 ax2 ax3],'x');
xlim(ax3,[t(1) t(end)]);

% Ensure identical horizontal tick positions
ax1.XTick = ax3.XTick;
ax2.XTick = ax3.XTick;

% Hide upper horizontal tick labels
ax1.XTickLabel = [];
ax2.XTickLabel = [];

xlabel(tl,'Time [s]', 'Interpreter','latex', 'FontSize',15, 'FontWeight','normal');

title(tl,sprintf('Position Comparison Averaged over MC (%d runs)', ...
    metrics.nRuns), 'Interpreter','latex', 'FontSize',15, 'FontWeight','normal');

if cfg.noisemodel.outliers.enabled
    axs = findobj(gcf, 'Type', 'axes');
    addFaultPatches(axs, cfg.noisemodel.outliers.times);
end

if cfg.plot.saveFigures
    saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_Pos_3D_Components_Comparison', ...
        'printPlotProgress', cfg.save.printPlotProgress, ...
        'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
        'exportPDF', cfg.save.exportPDF, ...
        'saveSVG', cfg.save.saveSVG);
end

%% Results MC -- Plot C: 3D position error over time
% Solid lines show epoch-wise RMSE across MC runs.
% Transparent bands show the 5th--95th percentile interval.

f=figure; hold on; grid on; box on;

for iFilter = 1:metrics.nFilters

    filtername = cfg.filters.names{iFilter};

    plotBand(t, ...
        metrics.position.p05(iFilter,:), ...
        metrics.position.p95(iFilter,:), ...
        C(iFilter,:), 0.10);

    plot(t, metrics.position.rmse(iFilter,:), ...
        'LineWidth',2,'Color', C(iFilter,:), ...
        'DisplayName', filtername);

end

xlim([t(1) t(end)]);

xlabel('Time [s]');

ylabel('3D position error [m]');

title(sprintf(['Monte-Carlo position performance: \n RMSE lines and ', ...
     '5th--95th percentile bands (%d runs)'], metrics.nRuns));

legend('show','Location','northeast','NumColumns',1);



if cfg.noisemodel.outliers.enabled
    axs = findobj(gcf, 'Type', 'axes');
    addFaultPatches(axs, cfg.noisemodel.outliers.times);
end

if cfg.plot.saveFigures
    saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_Pos_3D_RMSE', ...
        'printPlotProgress', cfg.save.printPlotProgress, ...
        'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
        'exportPDF', cfg.save.exportPDF, ...
        'saveSVG', cfg.save.saveSVG);
end

%% Results MC -- Plot D: position-only ANEES

f=figure; hold on; grid on; box on;

for iFilter = 1:metrics.nFilters

    filtername = cfg.filters.names{iFilter};

    plot(t, metrics.nees.position.nanees(iFilter,:), ...
        'LineWidth',2,'Color', C(iFilter,:), ...
        'DisplayName', filtername);

end

yline(metrics.nees.position.naneesExpected,'k-','Expected NEES = 1', ...
    'LineWidth',2,'HandleVisibility','off');

% 1-alpha confidence bounds (chi-square), normalized by the number of position states
yline(metrics.nees.position.lowerBound / metrics.nees.position.aneesExpected, 'k--', ...
    'LineWidth',1.5,'HandleVisibility','off');
yline(metrics.nees.position.upperBound / metrics.nees.position.aneesExpected, 'k--', ...
    sprintf('%.0f%% bounds', 100*(1-cfg.metrics.alpha)), ...
    'LineWidth',1.5,'HandleVisibility','off');


xlim([t(1) t(end)]);

xlabel('Time [s]');

ylabel('Position Normalized ANEES');

title(sprintf('Position consistency over %d Monte-Carlo runs',metrics.nRuns));

legend('show','Location','northeast','NumColumns',1);

if cfg.noisemodel.outliers.enabled
    axs = findobj(gcf, 'Type', 'axes');
    addFaultPatches(axs, cfg.noisemodel.outliers.times);
end

if cfg.plot.saveFigures
    saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_Pos_Only_ANEES', ...
        'printPlotProgress', cfg.save.printPlotProgress, ...
        'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
        'exportPDF', cfg.save.exportPDF, ...
        'saveSVG', cfg.save.saveSVG);
end

%% Results MC -- Plot E: full-state ANEES
% Disabled: the full-state NEES includes the receiver clock, whose synthetic
% truth does not match the simulated pseudoranges (generateGnssObservables.m,
% gnss.truePseudorange = trueRho). Uncomment once the clock truth is fixed.

%
% f=figure; hold on; grid on; box on;
%
% for iFilter = 1:metrics.nFilters
%
%     filtername = cfg.filters.names{iFilter};
%
%     plot(t, metrics.nees.fullState.nanees(iFilter,:), ...
%         'LineWidth',2,'Color', C(iFilter,:), ...
%         'DisplayName', filtername);
%
% end
%
% yline(metrics.nees.fullState.naneesExpected,'k-','Expected NEES = 1', ...
%     'LineWidth',2,'HandleVisibility','off');
%
%
% xlim([t(1) t(end)]);
%
% xlabel('Time [s]');
%
% ylabel('Full-state Normalized ANEES');
%
% title(sprintf('Full-state consistency over %d Monte-Carlo runs',metrics.nRuns));
%
% legend('show','Location','northeast','NumColumns',1);
%
% if cfg.noisemodel.outliers.enabled
%     axs = findobj(gcf, 'Type', 'axes');
%     addFaultPatches(axs, cfg.noisemodel.outliers.times);
% end
%
% if cfg.plot.saveFigures
%     saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_Full_State_ANEES', ...
%         'printPlotProgress', cfg.save.printPlotProgress, ...
%         'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
%         'exportPDF', cfg.save.exportPDF, ...
%         'saveSVG', cfg.save.saveSVG);
% end

%% Results MC -- Plot F: Estimated residuals

f=figure; hold on; grid on; box on;

for iFilter = 1:metrics.nFilters

    filtername = cfg.filters.names{iFilter};

    plot(t, metrics.residuals.meanNorm(iFilter,:), ...
        'LineWidth',2,'Color', C(iFilter,:), ...
        'DisplayName', filtername);

end

xlim([t(1) t(end)]);
xlabel('Time [s]');
ylabel('Norm residuals');
title(sprintf('Norm residuals over %d Monte-Carlo runs',metrics.nRuns));
legend('show','Location','northeast','NumColumns',1);

if cfg.noisemodel.outliers.enabled
    axs = findobj(gcf, 'Type', 'axes');
    addFaultPatches(axs, cfg.noisemodel.outliers.times);
end

if cfg.plot.saveFigures
    saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_Est_Residuals', ...
        'printPlotProgress', cfg.save.printPlotProgress, ...
        'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
        'exportPDF', cfg.save.exportPDF, ...
        'saveSVG', cfg.save.saveSVG);
end

%% Results MC -- Plot G: 3D position error over time alongisde number of visible satellites 
f=figure; tl = tiledlayout(2,1, 'TileSpacing','compact', 'Padding','compact');

% Top plot: 3D position error
ax1 = nexttile(tl); hold(ax1,'on'); grid(ax1,'on'); box(ax1,'on');

for iFilter = 1:metrics.nFilters

    filtername = cfg.filters.names{iFilter};

    plotBand(t, metrics.position.p05(iFilter,:), metrics.position.p95(iFilter,:), C(iFilter,:), 0.10);
    plot(ax1,t,metrics.position.rmse(iFilter,:), 'Color',C(iFilter,:), 'DisplayName',filtername);

end

ax1.YScale = 'log';
ylabel(ax1,'3D position error [m]');
legend(ax1,'show', 'Location','best', 'NumColumns',1, 'Interpreter','latex', 'FontSize',15);

% Bottom plot: Number of visible satellites

ax2 = nexttile(tl); hold(ax2,'on'); grid(ax2,'on'); box(ax2,'on');

stairs(ax2,t,scenario.gnss.nSat, 'Color','k','LineWidth',3);

ylim(ax2,[0 max(scenario.gnss.nSat)+2]);

% Integer satellite ticks
yticks(ax2,0:5:max(scenario.gnss.nSat)+2);

ylabel(ax2,'Number visible satellites');
xlabel(ax2,'Time [s]');

% Disable scientific notation for satellite count
ax1.XAxis.Exponent = 0;
ax2.XAxis.Exponent = 0;
ax2.YAxis.Exponent = 0;

% Synchronize horizontal axes
linkaxes([ax1 ax2],'x');
xlim(ax2,[t(1) t(end)]);

% Ensure identical horizontal tick positions
ax1.XTick = ax2.XTick;

% Hide upper horizontal tick labels
ax1.XTickLabel = [];


if cfg.noisemodel.outliers.enabled
    axs = findobj(gcf, 'Type', 'axes');
    addFaultPatches(axs, cfg.noisemodel.outliers.times);
end

if cfg.plot.saveFigures
    saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_3D_Pos_Err_Num_Sat', ...
        'printPlotProgress', cfg.save.printPlotProgress, ...
        'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
        'exportPDF', cfg.save.exportPDF, ...
        'saveSVG', cfg.save.saveSVG);
end

%% Results MC -- Plot H: CDF of 3D position errors

f = figure; axCDF = axes(f); hold(axCDF,'on'); grid(axCDF,'on'); box(axCDF,'on');

for iFilter = 1:metrics.nFilters

    filtername = cfg.filters.names{iFilter};

    [F,X] = ecdf(metrics.position.rmse(iFilter,:));

    stairs(axCDF,X,F, 'Color',C(iFilter,:), 'LineWidth',3, 'DisplayName',filtername);

end

xlabel(axCDF,'3D position error [m]');
ylabel(axCDF,'Cumulative probability');

ylim(axCDF,[0 1]);
xlim(axCDF,[0 inf]);

axCDF.XAxis.Exponent = 0;
axCDF.YAxis.Exponent = 0;

legend(axCDF,'show', 'Location','northeast', 'NumColumns',1);

if cfg.plot.saveFigures
    saveFig(f, 'filepath', cfg.paths.figures, 'filename', 'Fig_CDF_Pos_3D_Err', ...
        'printPlotProgress', cfg.save.printPlotProgress, ...
        'keepFiguresOpen', cfg.save.keepFiguresOpen, ...
        'exportPDF', cfg.save.exportPDF, ...
        'saveSVG', cfg.save.saveSVG);
end


end