function gnss = generateGnssObservables(truth, nEpochs, nCons, flagGPS, flagGAL, cfgData)
%--------------------------------------------------------------------------
% generateGnssObservables:  Generates synthetic GNSS observables from snapshot satellite 
%                           positions (static number of visible satellites and IDs) and Ground truth trajectory.
%
%   Inputs:
%       truth           - Contains GroundTruth data and reference state vector [struct]  
%       nEpochs         - Selected number of epochs for the simulation [1 x 1] (double)
%       nCons           - Selected number of GNSS constellations for the simulation [1 x 1] (double)
%       flagGPS         - Flag indicating whether GPS is enabled or not [1 x 1] (true or false)
%       flagGAL         - Flag indicating whether Galileo is enabled or not [1 x 1] (true or false)
%       cfgData         - Contains filenames and paths for the GNSS data .mat files that contain satellite positions and IDs [struct]
%
%   Outputs:
%       gnss            - Contains sythetic GNSS code observables, number of visible satellites, satellite positions and associated IDs [struct]
%                           truePseudorange    - Code observations [nEpochs x 1]
%                           satPosX            - Satellite position x component [nEpochs x 1]
%                           satPosY            - Satellite position y component [nEpochs x 1]
%                           satPosZ            - Satellite position z component [nEpochs x 1]
%                           nSat               - Number of visible satellites at eatch epoch [nEpochs x 1]
%                           satId              - Cell array id for visible satellites at epoch [nEpochs x nTotalSat], nTotalSat = 68 satellites (GPS + GAL) 
%
%--------------------------------------------------------------------------

%% Initial parameters from configuration
satPosFile = cfgData.satPosFile;
satInfoFile = cfgData.satInfoFile;
dataPath = cfgData.path;

%% Load GNSS satellite positions and IDs

dataSatPos = load(fullfile(dataPath, satPosFile));
dataSatInfo = load(fullfile(dataPath, satInfoFile));

%% Get IDs from visible satellites

nValidSat = size( dataSatPos.satellite_positions, 2 );
satelliteIds = dataSatInfo.SatelliteInformation(1).indexes; 
satelliteIdx = [];
satelliteIdsStr  = [];
if flagGPS
    tmp = ismember(satelliteIds, dataSatInfo.SatelliteInformation(1).GPS.indexes); 
    satelliteIdx = [satelliteIdx tmp];
    satelliteIdsStr = [satelliteIdsStr ["G" + string(satelliteIds(logical(satelliteIdx(:,1))))].'];
end
if flagGAL
    tmp = ismember(satelliteIds, dataSatInfo.SatelliteInformation(1).GAL.indexes); 
    satelliteIdx = [satelliteIdx tmp];
    satelliteIdsStr = [satelliteIdsStr ["E" + string(satelliteIds(logical(satelliteIdx(:,2)))-32)].'];

end
satelliteIdx = logical(satelliteIdx);

%% Generate GNSS code observations

truePseudorange = nan(nEpochs, nValidSat); % True pseudorange (ideal)
trueRho = nan(nEpochs, nValidSat); % True distance between receiver and satellites
satPos_X = nan(nEpochs, nValidSat);
satPos_Y = nan(nEpochs, nValidSat);
satPos_Z = nan(nEpochs, nValidSat);
nSat = nan(nEpochs, 1);
satId = cell(nEpochs, nValidSat);

% Snapshot satellites positions
satPos = dataSatPos.satellite_positions.';

% For loop for time evolution 
for t=1:nEpochs

    % Get current receiver position  
    pos = truth.position(t, :);
    
    % Copy same position over time (adapted for filtering estimation)
    satPos_X(t, :) = dataSatPos.satellite_positions(1,:);
    satPos_Y(t, :) = dataSatPos.satellite_positions(2,:);
    satPos_Z(t, :) = dataSatPos.satellite_positions(3,:);
    nSat(t, :) = nValidSat;
    satId(t, :) = cellstr(satelliteIdsStr);

    trueRho(t, :) = vecnorm( satPos -  pos, 2, 2 );
   
    for iCons = 1:nCons
        idx = satelliteIdx(:, iCons);
        truePseudorange(t, idx) = trueRho(t, idx) + truth.clk(t, iCons); 
    end
    
end

%% Store satellite-related info and ideal code measurements
gnss.truePseudorange = truePseudorange;
gnss.satPosX = satPos_X(1:nEpochs, :);
gnss.satPosY = satPos_Y(1:nEpochs, :);
gnss.satPosZ = satPos_Z(1:nEpochs, :);
gnss.nSat = nSat(1:nEpochs, :);
gnss.satId = satId(1:nEpochs, :);

end