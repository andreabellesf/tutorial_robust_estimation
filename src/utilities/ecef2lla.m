function [lat, lon, alt] = ecef2lla(x, y, z)
% ecef2lla: Convert Cartesian coordinates to Geodetic (LLH).

    if nargin == 1
        % If only one input is provided, it must be a matrix
        if size(x, 1) == 3
            % 3x100 matrix
            y = x(2, :);
            z = x(3, :);
            x = x(1, :);
        elseif size(x, 2) == 3
            % 100x3 matrix
            y = x(:, 2);
            z = x(:, 3);
            x = x(:, 1);
        else
            error('Input matrix must be either 3xN or Nx3.');
        end
    elseif nargin ~= 3
        error('Function requires either one input matrix or three separate vectors for x, y, z.');
    end
    
    % Ensure inputs are column vectors
    if isrow(x)
        x = x';
    end
    if isrow(y)
        y = y';
    end
    if isrow(z)
        z = z';
    end

    % Constants for WGS-84
    a = 6378137; % semi-major axis in meters
    f = 1/298.257223563; % flattening
    e2 = f * (2 - f); % square of eccentricity

    % Compute longitude
    lon = atan2(y, x);

    % Compute preliminary values
    p = hypot(x, y);
    lat = atan2(z, p * (1 - e2));

    % Iterative solution to refine latitude
    for i = 1:5
        N = a ./ sqrt(1 - e2 * sin(lat).^2);
        newLat = atan2(z + e2 * N .* sin(lat), p);
        if max(abs(newLat - lat)) < 1e-12 % Convergence tolerance
            break;
        end
        lat = newLat;
    end

    % Compute altitude
    N = a ./ sqrt(1 - e2 * sin(lat).^2);
    alt = p ./ cos(lat) - N;

    % Convert to degrees
    lat = rad2deg(lat);
    lon = rad2deg(lon);
end
