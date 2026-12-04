function [nees, neesPos, neesVel] = computeNees(error, P, idx)
%--------------------------------------------------------------------------
% computeNees:           Compute the normalized estimation error squared (NEES). 
%
%   Inputs:
%       error           - State estimation error       [nState x 1]
%       P               - Estimation error covariance  [nState x nState]
%       idx             - State vector indexes         [struct]
%
%   Outputs:
%       nees            - Full-state NEES value        [scalar]
%       neesPos         - Position-only NEES value     [scalar]
%       neesVel         - Velocity-only NEES value     [scalar]
%
%--------------------------------------------------------------------------

% Compute normalized estimation error squared for the full state
nees = quadraticForm(error,P);

% Compute position- and velocity- only NEES
neesPos = quadraticForm(error(idx.pos),P(idx.pos,idx.pos));
neesVel = quadraticForm(error(idx.pos),P(idx.vel,idx.vel));

end