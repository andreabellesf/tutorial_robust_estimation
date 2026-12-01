function [hx,H,R] = observationModel(state, satPos, nObs, clkMatrix, nCons, stdObs)

%% State indexing and variable initialization
[idx, nx] = stateIndex(nCons);

%% Measurement model and observation noise

hx = zeros(nObs, 1);
H = zeros(nObs, nx);

for i = 1:nObs

    % d = state(idx.pos) - satPos(i, :).';
    % rho = norm(d);
    delta = state(idx.pos).' - satPos(i, :);
    distance = sqrt(sum(delta.^2,2));
    clkOff = state(idx.clk(clkMatrix(i, :))); 


    % earthRotationCorr = satPos(i, 1:2)*[state(idx.pos(2)); - state(idx.pos(1))] * 2.432387790989725e-13;

    % hx(i) = distance + clkOff + earthRotationCorr;  
    hx(i) = distance + clkOff;

    H(i, idx.pos) = delta / distance;
    H(i, idx.vel) = zeros(1, numel(idx.vel));
    H(i, idx.clk)   = double(clkMatrix(i, :));
end

R = stdObs^2 * eye(nObs);

end