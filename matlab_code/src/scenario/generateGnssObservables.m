function gnss = generateGnssObservables(truth, cfg)

nEpochs = cfg.simulation.nEpochs;
nCons = cfg.simulation.nCons;

%% Load GNSS ephemeris 
fileName_satellitePositions = fullfile(cfg.paths.gnssData.synthetic, cfg.filename.gnssData.synthetic.satellitePositions);
load(fileName_satellitePositions);

fileName_satelliteInfo = fullfile(cfg.paths.gnssData.synthetic, cfg.filename.gnssData.synthetic.satelliteInfo);
load(fileName_satelliteInfo);

%% Generate GNSS observations
nSatellites = size( satellite_positions, 2 );
satelliteIds = SatelliteInformation(1).indexes; 
satelliteIdx = [];
satelliteIdsStr  = [];
if cfg.simulation.enableGPS
    tmp = ismember(satelliteIds, SatelliteInformation(1).GPS.indexes); 
    satelliteIdx = [satelliteIdx tmp];
    satelliteIdsStr = [satelliteIdsStr ["G" + string(satelliteIds(logical(satelliteIdx(:,1))))].'];
end
if cfg.simulation.enableGAL
    tmp = ismember(satelliteIds, SatelliteInformation(1).GAL.indexes); 
    satelliteIdx = [satelliteIdx tmp];
    satelliteIdsStr = [satelliteIdsStr ["E" + string(satelliteIds(logical(satelliteIdx(:,2)))-32)].'];

end
satelliteIdx = logical(satelliteIdx);

% True distance between receiver and satellites
trueRho = nan(nEpochs, nSatellites);
satPos_X = nan(nEpochs, nSatellites);
satPos_Y = nan(nEpochs, nSatellites);
satPos_Z = nan(nEpochs, nSatellites);
nSat = nan(nEpochs, 1);
satId = cell(nEpochs, nSatellites);

% True receiver's clock offset(s)
trueClkOffset = nan(nEpochs, nCons);

% True pseudorange (ideal)
truePseudorange = nan(nEpochs, nSatellites);

% For loop for time evolution 
for t=1:cfg.simulation.nEpochs
    satPos_X(t, :) = satellite_positions(1,:);
    satPos_Y(t, :) = satellite_positions(2,:);
    satPos_Z(t, :) = satellite_positions(3,:);
    nSat(t, :) = nSatellites;
    satId(t, :) = cellstr(satelliteIdsStr);

    trueRho(t, :) = vecnorm( satellite_positions(1:3,:) - repmat( truth.position(1:3,t), 1, nSatellites), 2, 1 ) .';
    
    if t==1
        trueClkOffset(t, :) = cfg.trajectory.initClkSigma .* randn(nCons,1);
    else
        trueClkOffset(t, :) = trueClkOffset(t-1, :) + cfg.trajectory.clkSigma .* cfg.simulation.dt .* randn(1,nCons);
    end

    for iCons = 1:nCons
        idx = satelliteIdx(:, iCons);
        truePseudorange(t, idx) = trueRho(t, idx) + trueClkOffset(t, iCons); 
    end
    
end

%% Store satellite-related info and ideal measurements
gnss.truePseudorange = trueRho;
gnss.satPosX = satPos_X(1:nEpochs, :);
gnss.satPosY = satPos_Y(1:nEpochs, :);
gnss.satPosZ = satPos_Z(1:nEpochs, :);
gnss.nSat = nSat(1:nEpochs, :);
gnss.satId = satId(1:nEpochs, :);

end