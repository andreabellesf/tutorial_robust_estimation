function [] = plotScenario(scenario, sample, nEpochs, flagRealData)
%--------------------------------------------------------------------------
% plotScenario:     Plots generated reference trajectory and velocity, GNSS
%                   snapshot skyplot, and synthetic code measurement errors 
%                   only for sythetic scenarios. 
%
%   Inputs:
%       scenario        - Contains time vector (.time), GroundTruth data and reference state 
%                           vector (.truth), GNSS data (.gnss) [struct]
%       sample          - GNSS realization-specific measurement
%       nEpochs         - Selected number of epochs for the simulation [1 x 1] (double)
%       flagRealData    - Flag indicating whether real data is enabled or
%                           not (plots only availble for sythetic scenario) 
%
%   Outputs:
%       
%--------------------------------------------------------------------------

%% Set default values for plotting options

setCustomPlottingOptions();

%% Reference trajectory plot
figure; hold on; grid on; box on; axis tight; 
plot( scenario.truth.position(1,:), scenario.truth.position(2,:)); 
xlabel('East (m)'); ylabel('North (m)'); 
title('Ground truth trajectory');

%% Velocity over time
if flagRealData
    warning('GT velocity unkown.');
else
    figure; hold on; grid on; box on; axis tight;
    plot(scenario.truth.velocity); 
    xlabel('time (s)'); ylabel('velocity (m/s)'); 
    legend('$v_{East}$','$v_{North}$','$v_{Up}$'); 
    title('Ground truth velocity');
end

%% GNSS Skyplot
% [az, el] = plotGnssSkyplot(scenario.gnss.satellitePosition.ECEF.', ...
%     cfg.trajectory.initialPosition.LLH, ...
%     scenario.gnss.satelliteId, ...
%     cfg); 

%% True pseudorange errors
if flagRealData
    warning('true pseudorange error unkown.');
else
    figure; hold on; grid on; box on; 
    plot(sample.gnss.truePseudorangeError); 
    xlabel('time (s)'); ylabel('true pseudorange error (m)'); 
    xlim([1 nEpochs]);
end

end