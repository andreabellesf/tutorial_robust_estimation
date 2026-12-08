function scenario = generateScenario(cfgScenario, cfgData, cfgTrajectory)
%--------------------------------------------------------------------------
% generateScenario:     Generates scenario struct from configuration parameters.
%
%   Inputs:
%       cfgScenario     - Configuration parameters related to the scenario [struct]
%       cfgTrajectory   - Configuration parameters related to the GNSS data [struct]
%       cfgData         - Configuration parameters related to the ground-truth trajectory [struct]
%
%   Outputs:
%       scenario - Contains time vector (.time), GroundTruth data and reference state vector (.truth), GNSS data (.gnss) [struct]
%                       - .time:    time vector [nEpochs x 1]
%                       - .truth: 
%                                   position:   3D position [nEpochs x 3]
%                                   velocity:   3D velocity [nEpochs x 3] (if available)
%                                   clk:        clock offsets for n GNSS constellations [nEpochs x nCons] (if available)
%                                   x:          full state vector [nEpochs x 6+nCons]
%                       - .gnss: 
%                                   truePseudorange:    code observations [nEpochs x 1]
%                                   satPosX:            satellite position x component [nEpochs x 1]
%                                   satPosY:            satellite position y component [nEpochs x 1]
%                                   satPosZ:            satellite position z component [nEpochs x 1]
%                                   nSat:               number of visible satellites at eatch epoch [nEpochs x 1]
%                                   satId:              cell array id for visible satellites at epoch [nEpochs x nTotalSat], nTotalSat = 68 satellites (GPS + GAL) 
%
%--------------------------------------------------------------------------

%% Initial parameters from configuration

nEpochs = cfgScenario.nEpochs;
nCons = cfgScenario.nCons;
dt = cfgScenario.dt;
flagGPS = cfgScenario.enableGPS;
flagGAL = cfgScenario.enableGAL;

%% Construct Time vector

scenario.time = (0:nEpochs-1).' * dt;

%% Generate ground truth 

% Function to generate scenario.truth and the state estimation reference (position, velocity and clock offset)
scenario.truth = generateTrajectory(nEpochs, nCons, dt, cfgTrajectory);

%% Generate sythentic GNSS measurements 

% Function to generate synthetic code measurements 
scenario.gnss = generateGnssObservables(scenario.truth, nEpochs, nCons, flagGPS, flagGAL, cfgData);

end
