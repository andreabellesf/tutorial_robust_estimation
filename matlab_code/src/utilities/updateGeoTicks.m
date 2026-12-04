function updateGeoTicks(ax, mapCRS)

    xTicks = ax.XTick;
    yTicks = ax.YTick;

    % Reference coordinates at the center of the visible map
    xCenter = mean(ax.XLim);
    yCenter = mean(ax.YLim);

    % Convert Easting ticks to longitude
    [~, lonTicks] = projinv(mapCRS, ...
        xTicks, yCenter*ones(size(xTicks)));

    % Convert Northing ticks to latitude
    [latTicks, ~] = projinv(mapCRS, ...
        xCenter*ones(size(yTicks)), yTicks);

    % Update tick labels
    ax.XTickLabel = compose('%.4f', lonTicks);
    ax.YTickLabel = compose('%.4f', latTicks);

end