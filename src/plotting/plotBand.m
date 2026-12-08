function plotBand(x,lower,upper,color,alphaValue,ax)
%--------------------------------------------------------------------------
% plotBand:    Plot a shaded envelope between lower and upper bounds.
%
% Inputs:
%   x          - Horizontal axis values       [N x 1] or [1 x N]
%   lower      - Lower envelope bounds        [N x 1] or [1 x N]
%   upper      - Upper envelope bounds        [N x 1] or [1 x N]
%   color      - Envelope face color          [1 x 3] RGB triplet
%   alphaValue - Face transparency            [scalar, 0 to 1]
%   ax         - Target axes handle           [optional, default: gca]
%
% Outputs:
%
% Notes:
%   Nonfinite data points are excluded.
%   The shaded envelope is excluded from the legend.
%   
%--------------------------------------------------------------------------

    if nargin < 6 || isempty(ax)
        ax = gca;
    end

    x = x(:).';
    lower = lower(:).';
    upper = upper(:).';

    good = isfinite(x) & isfinite(lower) & isfinite(upper);
    x = x(good);
    lower = lower(good);
    upper = upper(good);

    if isempty(x)
        return;
    end

    fill(ax,[x fliplr(x)],[lower fliplr(upper)],color, ...
        'FaceAlpha',alphaValue, ...
        'EdgeColor','none', ...
        'HandleVisibility','off');
end