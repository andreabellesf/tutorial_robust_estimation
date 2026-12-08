function truth = generateTrajectory(nEpochs, nCons, dt, cfgTrajectory)
%--------------------------------------------------------------------------
% generateTrajectory:   Generates GroundTruth and reference state vector (position, velocity, clock offset(s))
%                       from the simulation and trajectory configuration parameters and saves it into truth struct.
%
%   Inputs:
%       nEpochs         - Selected number of epochs for the simulation [1 x 1] (double)
%       nCons           - Selected number of GNSS constellations for the simulation [1 x 1] (double)
%       dt              - Selected time step (in seconds) [1 x 1] (double)
%       cfgTrajectory   - Configuration parameters for the trajectory [struct]
%
%   Outputs:
%       truth           - Contains GroundTruth data and reference state vector (.truth) [struct]
%                           position   - 3D position [nEpochs x 3]
%                           velocity   - 3D velocity [nEpochs x 3] (if available)
%                           clk        - Clock offsets for n GNSS constellations [nEpochs x nCons] (if available)
%                           x          - Full state vector [nEpochs x nState]
%--------------------------------------------------------------------------

%% Initialize reference solution for ground truth generation

[idx, nState] = stateIndex(nCons);
nPos = numel(idx.pos);
nVel = numel(idx.vel);
nClk = numel(idx.clk);

% Create variables for the state --> receiver position, velocity, clock offsets (one per GNSS constellation)
state = nan( nState, nEpochs );  
state(:,1) = [    cfgTrajectory.initialPosition(:) + cfgTrajectory.initPosSigma*randn(3,1); ... % random initialization of the initial position
                            cfgTrajectory.initialVelocity(:) + cfgTrajectory.initVelSigma*randn(3,1); ... % random initialization of the initial velocity
                            cfgTrajectory.initClkSigma*randn(nClk,1) ];                                   % random initialization of the clock offset(s)



%% Define motion model matrices

switch cfgTrajectory.type

    case 'constant_velocity'

        assert(nPos == nVel, ...
            'Constant-velocity model requires nPos == nVel.');

        F = [eye(nPos),          dt*eye(nPos,nVel), zeros(nPos,nClk);
             zeros(nVel,nPos),   eye(nVel),         zeros(nVel,nClk);
             zeros(nClk,nPos),   zeros(nClk,nVel),  eye(nClk)];

        Fq = [0.5*dt^2*eye(nPos,nVel), zeros(nPos,nClk);
              dt*eye(nVel),            zeros(nVel,nClk);
              zeros(nClk,nVel),        dt*eye(nClk)];

        Qw = blkdiag( diag(cfgTrajectory.accSigma(:).^2), cfgTrajectory.clkSigma^2*eye(nClk));

        Lw = chol(Qw,'lower');

    % case '...'
    otherwise
        error('unrecognized option for generating the trajectory')
end

%% Time recursion
for t = 2:nEpochs
    state(:,t) = F*state(:,t-1) + Fq*Lw*randn(nVel+nClk,1); % Reference solution

end

%% Store ground truth 
truth.position  = state(idx.pos,:).';
truth.velocity  = state(idx.vel,:).';
truth.clk       = state(idx.clk,:).';
truth.x         = state.';

end