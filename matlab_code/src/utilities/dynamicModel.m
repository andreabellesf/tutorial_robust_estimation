function [F, Q] = dynamicModel(nCons, trajectoryType, dt, velSigma, clkSigma)

%% State indexing
[idx, nx] = stateIndex(nCons);

%% Dynamic model and process noise
F = eye(nx);


switch trajectoryType
    case 'constant_velocity'
        
        F = [eye(3), dt*eye(3), zeros(3,nCons);
            zeros(3), eye(3), zeros(3,nCons);
            zeros(nCons, 3), zeros(nCons, 3), eye(nCons)];

        Fq = [0.5*dt^2*eye(3), zeros(3,nCons);                     
            dt*eye(3), zeros(3, nCons);
            zeros(nCons, 3), dt*eye(nCons)];

        Qw = blkdiag( diag(velSigma(:).^2), clkSigma^2*eye(nCons));

        Q = Fq * Qw * Fq.';

        % F = [eye(3), dt*eye(3), zeros(3,nCons);
        %     zeros(3), eye(3), zeros(3,nCons);
        %     zeros(nCons,6+nCons)];
        % Gpv = [0.5*dt^2*eye(3);
        %     dt*eye(3)];
        % 
        % Qpv = Gpv * diag(velSigma(:).^2) * Gpv.';
        % 
        % Q = blkdiag(Qpv, clkSigma^2*eye(nCons));

end



end
