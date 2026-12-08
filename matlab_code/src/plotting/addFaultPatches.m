function addFaultPatches(ax, epochs)
%--------------------------------------------------------------------------
% addFaultPatches:    Create grey patches for outliers (if present).
%
% Inputs:
%   ax                - Figure axes
%   epochs            - time intervals when outliers are present [nOutIntervals x 2]
%                           nOutIntervals   - number of time intervals when
%                           outliers are presents (Extract intervals from fault log)
%                           epochs = [start_time end time; ... <-- interval 1  
%                                     start_time end_time; ... <-- interval 2  
%                                      ...];               ... <-- interval nOutIntervals 
%
% Outputs:
%   
%--------------------------------------------------------------------------

% Current y-axis limits

I = numel(ax);

for i=1:I

    ax_i = ax(i);
    yl = ylim(ax_i);

    J = size(epochs, 1);
    
    % Add one patch per fault interval
    for j = 1:J
        x1 = epochs(j, 1); % start time
        x2 = epochs(j, 2); % end time
        p = patch(ax_i, ...
            [x1 x2 x2 x1], ...
            [yl(1) yl(1) yl(2) yl(2)], ...
            [0.7 0.7 0.7], ...
            'FaceAlpha', 0.6, ...
            'EdgeColor', 'none', ...
            'HandleVisibility', 'off');
        uistack(p, 'bottom');
    end

end

end