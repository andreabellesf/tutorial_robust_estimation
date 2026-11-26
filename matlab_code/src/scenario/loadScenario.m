function scenario = loadScenario(cfg)

nEpochs = cfg.simulation.nEpochs;
nCons = cfg.simulation.nCons;

%% Load data 
filename = fullfile(cfg.paths.gnssData.real, cfg.filename.gnssData.real.name);
load(filename);

%% Time vector

if nEpochs > numel(GroundTruth.time)
    error('Requested %d epochs, but only %d ground truth epochs are available.', ...
          nEpochs, numel(GroundTruth.time));
end

scenario.time = GroundTruth.time(1:nEpochs);

%% Load ground truth

if ~isfield(GroundTruth, 'position')
    error('Ground Truth position is missing.')
else
    scenario.truth.position = GroundTruth.position(1:nEpochs, :).';
end
if ~isfield(GroundTruth, 'velocity')
    warning('Ground Truth velocity is missing. Default values set to NaN.');
    scenario.truth.velocity = nan(3, nEpochs);
end
if ~isfield(GroundTruth, 'clockOffset')
    warning('Ground Truth receiver clock offset(s) is missing. Default values set to NaN.');
    scenario.truth.clk = nan(nCons, nEpochs);
end

scenario.truth.x = [scenario.truth.position; 
                    scenario.truth.velocity; 
                    scenario.truth.clk];


%% Load real GNSS measurements 

scenario.gnss.truePseudorange = codeObs(1:nEpochs, :);
scenario.gnss.satPosX = satPos_X(1:nEpochs, :);
scenario.gnss.satPosY = satPos_Y(1:nEpochs, :);
scenario.gnss.satPosZ = satPos_Z(1:nEpochs, :);
scenario.gnss.nSat = nSat(1:nEpochs, :);
scenario.gnss.satId = satId(1:nEpochs, :);
% scenario.gnss.tropoCorr = tropoCorr(1:nEpochs, :);
% scenario.gnss.ionoCorr = ionoCorr(1:nEpochs, :);
% scenario.gnss.svClkOff = svClkOff(1:nEpochs, :);

end