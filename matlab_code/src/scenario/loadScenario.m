function scenario = loadScenario(cfgScenario, cfgData)
%--------------------------------------------------------------------------
% loadScenario:     Loads .mat files containing GroundTruth and GNSS data and 
%                   saves it into scenario struct.
%
%   Inputs:
%       cfgScenario     - Configuration parameters for the scenario [struct]
%       cfgData         - Configuration parameters for the Ground Truth and GNSS data [struct]
%
%   Outputs:
%       scenario        - Contains time vector (.time), GroundTruth data and reference state vector (.truth), GNSS data (.gnss) [struct]
%                           .time                       - Time vector [nEpochs x 1]
%                           .truth 
%                                   position            - 3D position [nEpochs x 3]
%                                   velocity            - 3D velocity [nEpochs x 3] (if available)
%                                   clk                 - Clock offsets for n GNSS constellations [nEpochs x nCons] (if available)
%                                   x                   - Full state vector [nEpochs x 6+nCons]
%                           .gnss 
%                                   truePseudorange     - Code observations [nEpochs x 1]
%                                   satPosX             - Satellite position x component [nEpochs x 1]
%                                   satPosY             - Satellite position y component [nEpochs x 1]
%                                   satPosZ             - Satellite position z component [nEpochs x 1]
%                                   nSat                - Number of visible satellites at eatch epoch [nEpochs x 1]
%                                   satId               - Cell array id for visible satellites at epoch [nEpochs x nTotalSat], nTotalSat = 68 satellites (GPS + GAL) 
%
%--------------------------------------------------------------------------

%% Initial parameters from configuration

nEpochs = cfgScenario.nEpochs;
nCons = cfgScenario.nCons;
dataFile = cfgData.name;
dataPath = cfgData.path;

%% Load scenario data 

Data = load(fullfile(dataPath, dataFile));

%% Time vector

if nEpochs > numel(Data.GroundTruth.time)
    error('Requested %d epochs, but only %d ground truth epochs are available.', ...
          nEpochs, numel(Data.GroundTruth.time));
end

scenario.time = Data.GroundTruth.time(1:nEpochs);
scenario.time = scenario.time(:);

%% Load ground truth

if ~isfield(Data.GroundTruth, 'position')
    error('Ground Truth position is missing.')
else
    if size(Data.GroundTruth.position,2) ~= 3
        if size(Data.GroundTruth.position,1) == 3
            Data.GroundTruth.position = Data.GroundTruth.position.';
        else
            error('Matrix must have dimensions 3xN or Nx3.');
        end
    end

    scenario.truth.position = Data.GroundTruth.position(1:nEpochs, 1:3);
end
if ~isfield(Data.GroundTruth, 'velocity')
    warning('Ground Truth velocity is missing. Default values set to NaN.');
    scenario.truth.velocity = nan(3, nEpochs);
else
    if size(Data.GroundTruth.velocity,2) ~= 3
        if size(Data.GroundTruth.velocity,1) == 3
            Data.GroundTruth.velocity = Data.GroundTruth.velocity.';
        else
            error('Matrix must have dimensions 3xN or Nx3.');
        end
    end

    scenario.truth.velocity = Data.GroundTruth.velocity(1:nEpochs, 1:3);

end
if ~isfield(Data.GroundTruth, 'clockOffset')
    warning('Ground Truth receiver clock offset(s) is missing. Default values set to NaN.');
    scenario.truth.clk = nan(nEpochs, nCons);
end

scenario.truth.x = [scenario.truth.position, scenario.truth.velocity, scenario.truth.clk];


%% Load real GNSS measurements 

scenario.gnss.truePseudorange = Data.codeObs(1:nEpochs, :);
scenario.gnss.satPosX = Data.satPos_X(1:nEpochs, :);
scenario.gnss.satPosY = Data.satPos_Y(1:nEpochs, :);
scenario.gnss.satPosZ = Data.satPos_Z(1:nEpochs, :);
scenario.gnss.nSat = Data.nSat(1:nEpochs, :);
scenario.gnss.satId = Data.satId(1:nEpochs, :);

end