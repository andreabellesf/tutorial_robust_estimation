function [error, errorPos, errorVel] = computeEstimationErrors(xEst, xTrue, idx)
%--------------------------------------------------------------------------
% computeEstimationErrors:           Compute errors between estimated state 
%                                    ground truth reference state. 
%
%   Inputs:
%       xEst            - Estimated state vector   [nState x 1]
%       xTrue           - True state vector        [nState x 1]
%       idx             - State vector indexes     [struct]
%
%   Outputs:
%       error           - State estimation error   [nState x 1]
%       errorPos        - Position state estimation error   [nPos x 1]
%       errorVel        - Velocity state estimation error   [nVel x 1]
%
%--------------------------------------------------------------------------

% Compute estimation error full state
error = xEst - xTrue;

% Compute position- and velocity- only estimation errors
errorPos = error(idx.pos, :);
errorVel = error(idx.vel, :);

end