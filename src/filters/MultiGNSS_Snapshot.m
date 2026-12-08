function [pos, clkOffset, residuals, P, G, reliable] = MultiGNSS_Snapshot( pseudorange, satPos, varargin)
%--------------------------------------------------------------------------
% MultiGNSS_Snapshot: Weighted least-squares GNSS positioning using code
%                       measurements
%
%   Inputs:
%       pseudorange         - N-by-1 corrected pseudoranges, in metres.
%       satPos              - N-by-3 satellite ECEF positions, in metres.
%
%   Name-value options:
%       'nCons'             - Number of constellations available (default 1)
%       'clkMatrix'         - N-by-K clock indicator/design matrix. Examples:
%                             ones(N,1) for a shared receiver clock; 
%                             [ones(nGPS,1),zeros(nGPS,1); zeros(nGAL,1),ones(nGAL,1)] 
%                             for separate clocks.
%       'subset'            - Selected observation indices or N-element logical
%                             mask. [] (default) means all observations.
%       'obsCovR'           - N-by-N covariance for the full observations, or
%                             M-by-M covariance already restricted to subset.
%                             Default: identity covariance.
%       'initPosition'      - Initial ECEF position, 3-by-1 (default [0;0;0]).
%       'initClockOffset'   - Initial receiver clock offset, nCons-by-1 (default [0;0]).
%       'maxIter'           - Maximum WLS iterations (default 100).
%       'errorTol'          - Position-update convergence tolerance, m (1e-6).
%       'conditionCheck'    - Maximum condition number of weighted G (1000).
%
% Outputs:
%       pos                 - 3-by-1 estimated ECEF receiver position, metres.
%       clkOffset           - K-by-1 receiver clock biases, in metres (divide by c for s).
%       residuals           - M-by-1 post-fit pseudorange residuals, metres.
%       P                   - (3+K)-by-(3+K) formal state covariance.
%       G                   - M-by-(3+K) final design matrix.
%       reliable            - True if solution is valid and converged.
%
%--------------------------------------------------------------------------

%% Input validation

% Validate observation data
validateattributes(pseudorange, {'numeric'}, {'real'}, mfilename, 'pseudorange');

% Ensure column-vector representation of pseudorange measurements
pseudorange = double(pseudorange(:));
nSat = numel(pseudorange);

% Validate satellite positions
validateattributes(satPos, {'numeric'}, {'real','size',[nSat,3]}, mfilename, 'satPos');
satPos = double(satPos);

%% Parse optional input parameters

parser = inputParser;
parser.FunctionName = mfilename;

% Constellation configuration and observation selection
addParameter(parser, 'nCons', 1, @(x) isnumeric(x) && isreal(x) && isscalar(x) && isfinite(x) && x>=1 && x==floor(x));
addParameter(parser, 'clkMatrix', [], @(x) (isnumeric(x) || islogical(x)) && ismatrix(x) && isreal(x) && all(isfinite(x(:))));
addParameter(parser, 'subset', [], @(x) (isnumeric(x) || islogical(x)) && isreal(x));

% Observation covariance
addParameter(parser, 'obsCovR', [],  @(x) isnumeric(x) && ismatrix(x) && isreal(x));

% Initial state parameters
addParameter(parser, 'initPosition', [0;0;0],  @(x) isnumeric(x) && isreal(x) && numel(x)==3 && all(isfinite(x(:))));
addParameter(parser, 'initClockOffset', 0, @(x) isnumeric(x) && isreal(x) && isvector(x) && all(isfinite(x(:))));

% Iterative solver parameters
addParameter(parser, 'maxIter', 100,  @(x) isnumeric(x) && isreal(x) && isscalar(x) && isfinite(x) && x>=1 && x==floor(x));
addParameter(parser, 'errorTol', 1e-6,  @(x) isnumeric(x) && isreal(x) && isscalar(x) && isfinite(x) && x>0);
addParameter(parser, 'conditionCheck', 1000, @(x) isnumeric(x) && isreal(x) && isscalar(x) && isfinite(x) && x>=1);

parse(parser, varargin{:});
opts = parser.Results;

%% Constellation configuration

% Determine full state dimensions
nCons  = opts.nCons;
nState = 3 + nCons;

% Construct default clock mapping for single-constellation positioning
if isequal(opts.clkMatrix, [])
    if nCons == 1
        opts.clkMatrix = ones(nSat,1);
    else
        error('clkMatrix must be provided for multiple constellations.');
    end
end

% Validate constellation-specific clock mapping matrix
if ~isequal(size(opts.clkMatrix), [nSat,nCons])
    error('clkMatrix must be an nSat x nCons matrix.');
end

%% Observation selection

% Resolve observation subset into satellite indices
subset = opts.subset;

if islogical(subset)

    if numel(subset) ~= nSat
        error('Logical subset must have nSat elements.');
    end

    subset = find(subset(:));

elseif isempty(subset)

    subset = (1:nSat).';

else

    subset = subset(:);

    if any(~isfinite(subset) | subset~=floor(subset) | subset<1 | subset>nSat) || numel(unique(subset))~=numel(subset)
        error('subset must contain unique integer indices between 1 and nSat.');
    end
end

% Extract selected observations and satellite positions
yObs = pseudorange(subset);
sv   = satPos(subset,:);
C    = double(opts.clkMatrix(subset,:));

% Number of selected observations
m = numel(subset);

%% Initialize estimation outputs

% Maintain fixed output dimensions across epochs
pos       = nan(3,1);
clkOffset = nan(nCons,1);
residuals = nan(m,1);
P         = nan(nState,nState);
G         = nan(m,nState);
reliable  = false;

% Handle empty observation data
if m == 0
    warning('No observations available for positioning.');
    return;
end

% Validate selected observation data
validateattributes(yObs, {'numeric'}, ...
    {'real','finite'}, mfilename, 'pseudorange');

validateattributes(sv, {'numeric'}, ...
    {'real','finite'}, mfilename, 'satPos');

%% Clock state observability

% Identify clock states associated with observed constellations
idxClockActive = any(C ~= 0,1);

% Remove unobservable clock columns from the internal estimation problem
C = C(:,idxClockActive);

% Determine reduced state dimensions
nClock     = nnz(idxClockActive);
nStateRed  = 3 + nClock;
idxStateRed = [1:3, 3 + find(idxClockActive)];

% Check observation sufficiency
if m < nStateRed
    warning('Insufficient observations.');
    return;
end

% Check clock state observability
if rank(C) < nClock
    warning('Constellation clock mapping matrix is rank deficient.');
    return;
end

%% Observation covariance

% Construct covariance matrix for selected observations
R = opts.obsCovR;

if isempty(R)

    R = eye(m);

elseif isequal(size(R), [nSat,nSat])

    R = R(subset,subset);

elseif ~isequal(size(R), [m,m])

    error('obsCovR must be nSat-by-nSat or m-by-m.');

end

R = double(R);

% Validate observation covariance
if ~isreal(R) || any(~isfinite(R(:)))
    error('Observation covariance must be real and finite.');
end

% Check symmetry within numerical tolerance
symTol = 1e-12 * max(norm(R,'fro'), realmin);

if norm(R-R.','fro') > symTol
    error('Observation covariance must be symmetric.');
end

% Remove numerical asymmetry
R = (R + R.') / 2;

% Compute Cholesky factor for observation whitening
[L,cholFlag] = chol(R,'lower');

if cholFlag ~= 0
    error('Observation covariance must be positive definite.');
end

%% Initialize internal estimation variables

% Initial receiver position
posIter = double(opts.initPosition(:));

% Initial constellation clock offsets
if isscalar(opts.initClockOffset)

    clkOffsetInit = repmat(opts.initClockOffset,nCons,1);

elseif numel(opts.initClockOffset) == nCons

    clkOffsetInit = opts.initClockOffset(:);

else

    error('initClockOffset must be a scalar or an nCons-element vector.');

end

% Retain only observable clock states
clkOffsetIter = double(clkOffsetInit(idxClockActive));

%% Iterative weighted least-squares estimation

for iteration = 1:opts.maxIter

    % Compute satellite-to-receiver displacement vectors and ranges
    delta    = posIter.' - sv;
    distance = sqrt(sum(delta.^2,2));

    % Check for invalid geometric ranges
    if any(~isfinite(distance) | distance<=0)
        warning('Invalid geometric ranges.');
        break;
    end

    % Construct measurement Jacobian and pre-fit residuals
    GIter         = [delta ./ distance, C];
    residualsIter = yObs - distance - C*clkOffsetIter;

    % Whiten measurement Jacobian and residuals
    A = L\GIter;
    b = L\residualsIter;

    % Validate numerical properties of the whitened system
    if any(~isfinite(A(:))) || any(~isfinite(b))
        warning('Invalid whitened observation system.');
        break;
    end

    % Check measurement geometry and numerical conditioning
    if rank(A) < nStateRed || cond(A) >= opts.conditionCheck
        warning('GNSS geometry is rank deficient or poorly conditioned.');
        break;
    end

    % Compute WLS state correction
    step = A\b;

    % Check validity of the state correction
    if any(~isfinite(step))
        warning('Invalid WLS state correction.');
        break;
    end

    % Update receiver position and clock offsets
    posIter       = posIter + step(1:3);
    clkOffsetIter = clkOffsetIter + step(4:end);

    % Check convergence of position and clock states
    if norm(step) <= opts.errorTol

        % Recompute geometry at the final estimated state
        delta    = posIter.' - sv;
        distance = sqrt(sum(delta.^2,2));

        if any(~isfinite(distance) | distance<=0)
            break;
        end

        % Recompute measurement Jacobian and whitened system
        GIter = [delta ./ distance, C];
        A     = L\GIter;

        % Validate final measurement geometry
        if any(~isfinite(A(:))) || rank(A) < nStateRed || cond(A) >= opts.conditionCheck

            warning('Final GNSS geometry is invalid or poorly conditioned.');
            break;
        end

        % Compute post-fit residuals
        residualsIter = yObs - distance - C*clkOffsetIter;

        % Compute estimation covariance 
        PIter = (A.'*A)\eye(nStateRed);

        % Enforce numerical symmetry of the covariance matrix
        PIter = (PIter + PIter.') / 2;

        % Validate final estimation results
        if any(~isfinite(residualsIter)) || any(~isfinite(PIter(:)))
            warning('Invalid final estimation results.');
            break;
        end

        % Map reduced estimates to the full state representation
        pos                       = posIter;
        clkOffset(idxClockActive) = clkOffsetIter;
        residuals                 = residualsIter;
        G(:,idxStateRed)          = GIter;
        P(idxStateRed,idxStateRed) = PIter;

        % Mark solution as reliable
        reliable = true;
        return;

    end
end

%% Handle unsuccessful estimation

% Outputs retain their initialized NaN values
warning('GNSS WLS solution did not converge to a reliable solution.');

end
