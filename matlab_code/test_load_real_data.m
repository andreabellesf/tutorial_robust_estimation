%% Test script to load real GNSS data

clear all; close all; clc;

%%% Load files and functions in subdir
myFolder = fileparts(which(mfilename)); % Determine where your m-file's folder is.
addpath(genpath(myFolder)); % Add that folder plus all subfolders to the path.
% Location of this file
root = fileparts(mfilename('fullpath'));
% path      = fullfile(root, 'data/real');
path      = root;

%% Config
filename = 'doy188_2026_COM14_broadcast_code.mat';
filenameFig = 'dataset_Munich_DOY188_2026_Car_nEpochs_4000';
% filename = 'berlin_waters_scene03_FrontLeft_broadcast_code';
nEpochs = 14284; % 14284
% nEpochs = 1639; 
nCons = 2;
nSatTotal = 68;

%% Load data 
fileName = fullfile(path, filename);
load(fileName);

tmpCode = data.obs_code(:, :,1);
nEpochsTotal = size(tmpCode, 1); 
rowCode = find(sum(~isnan(tmpCode), 2) >= 5, 1, 'first');
tmpCodeCorr = data.obs_code_corrected(:, :,1);
tmpCodeCorrER = data.obs_code_corrected(:, :,1);
rowCodeCorr = find(sum(~isnan(tmpCodeCorr), 2) >= 5, 1, 'first');
% rowCodeCorr = 10000; 
[rowSv, col] = find(data.svStatus);
% epochInit = rowCodeCorr;
epochInit = 1;
epochEnd  = epochInit+nEpochs-1; % nEpochs
% epochEnd  = nEpochs-epochInit;
epochs = epochInit:1:epochEnd;
nEpochs = numel(epochs);
dt = 1;

nSatTmp = nan(nEpochs,1);
nSatGnss = nan(nEpochs, nCons);
satIdTmp = num2cell(nan(nEpochs, nSatTotal));

svAzim = nan(nEpochs,nSatTotal);
svElev = nan(nEpochs,nSatTotal);
svSnr = nan(nEpochs,nSatTotal);

sppSolutionTmp = nan(nEpochs, 3+nCons);
sppResiduals = cell(nEpochs);

for t = 1:nEpochs
    
    k = epochs(t);
    
    % idxSat = find(data.svStatus(k, :));
    idxSat = find(~isnan(tmpCodeCorr(k, 1:nSatTotal)));
    % idxSat = find(~isnan(data.SV_PosX(k, :)));
    idSat = data.satellite_id(idxSat);
    nSatTmp(t) = numel(idxSat);
    
    satIdTmp(t,idxSat) = idSat;
    nSatGnss(t,:) = [ sum(startsWith(idSat, 'G')), sum(startsWith(idSat, 'E'))];
    svId = find(~isnan(tmpCodeCorr(k,1:nSatTotal)));

    clockMatrix = zeros(nSatTmp(t), nCons);
    clockMatrix(:,1) = startsWith(idSat, 'G');
    clockMatrix(:,2) = startsWith(idSat, 'E');

    % Detect and remove all-zero columns in case no measurements for one of
    % the two cons are are available
    validCols = any(clockMatrix ~= 0, 1);
    clockMatrix = clockMatrix(:, validCols);

    satPos = [data.SV_PosX(k, idxSat).' ...
                data.SV_PosY(k, idxSat).' ...
                data.SV_PosZ(k, idxSat).' ]; 

    
    pseudorange = tmpCodeCorr(k, idxSat);
    pseudorange = pseudorange(:);

    tropoCorr = data.troposphere_m(k, idxSat).';
    ionoCorr = data.ionosphere_delay_m(k, idxSat, 1).';
    svClkOff = data.svClkOff(k, idxSat).';

    if any(isnan(pseudorange))
        warning('pseudorange contains NaN values.')
    end

    % [pos, clkOffset, residuals, P, G, reliable] = MultiGNSS_Snapshot( pseudorange, satPos, ...
    %                                                 'clkMatrix', clockMatrix, ...
    %                                                 'tropoCorr', tropoCorr, ...
    %                                                 'ionoCorr', ionoCorr, ...
    %                                                 'svClkOff', svClkOff);

    [pos, clkOffset, residuals, P, G, reliable, pseudorangeCorrER] = MultiGNSS_Snapshot_2( pseudorange, satPos, ...
                                                                        'clkMatrix', clockMatrix, ...
                                                                        'tropoCorr', tropoCorr, ...
                                                                        'ionoCorr', ionoCorr, ...
                                                                        'svClkOff', svClkOff);

    tmpCodeCorrER(k, idxSat) = pseudorangeCorrER;

    sppSolutionTmp(t, 1:3) = pos;
    sppSolutionTmp(t, 3 + find(validCols)) = clkOffset;
    sppResiduals{t} = residuals;

    if ~isempty(pseudorange) && ~isempty(satPos)
        
        [svElev(t,svId), svAzim(t,svId)] = satelliteAzimthElevation(satPos, pos);
        svSnr(t,svId) = data.obs_snr(k,svId);

    end

end

epochs = 10285:14284;
nEpochs = numel(epochs);
time = (0:nEpochs-1).' * dt;

posErr = sppSolutionTmp(epochs, 1:3) - data.GroundTruth(epochs, 3:end);
posErrSquared = sum(posErr.^2, 2);
rmse = sqrt(mean(posErrSquared, 3));

%% Visualization
set(groot,'defaultFigureColor','w')
set(groot,'defaulttextinterpreter','latex');  
set(groot, 'defaultAxesTickLabelInterpreter','latex');  
set(groot, 'defaultLegendInterpreter','latex');  
set(groot,'defaultAxesFontSize',13);
set(groot,'DefaultAxesXGrid','on')
set(groot,'DefaultAxesYGrid','on')

f=figure; plot(time, rmse, 'LineWidth', 2); %grid on; 
xlim([time(1) time(end)])
xlabel('epochs','Interpreter','latex');
ylabel('3D Position RMSE [m]','Interpreter','latex');
title("3D Position Estimation Errors", 'Interpreter','latex')

saveFig(f, 'filepath', path, 'filename', ['Fig_Pos_3D_RMSE_' filenameFig], ...
    'printPlotProgress', true, ...
    'keepFiguresOpen', true, ...
    'exportPDF', true);

f=figure; plot(time, rmse, 'LineWidth', 2); %grid on; 
xlim([time(1) time(end)])
xlabel('epochs','Interpreter','latex');
ylabel('3D Position RMSE [m]','Interpreter','latex');
title("3D Position Estimation Errors", 'Interpreter','latex')
yscale('log')

saveFig(f, 'filepath', path, 'filename', ['Fig_Pos_3D_RMSE_Log_' filenameFig], ...
    'printPlotProgress', true, ...
    'keepFiguresOpen', true, ...
    'exportPDF', true);

svElevTmp = svElev(epochs, :);
svAzimTmp = svAzim(epochs, :);
svSnrTmp = svSnr(epochs, :);
select=~isnan(svElevTmp);
aux1=svElevTmp(select);
f=skyPlot(svElevTmp(select), svAzimTmp(select), 'snr', svSnrTmp(select));

saveFig(f, 'filepath', path, 'filename', ['Fig_SkyPlot_' filenameFig], ...
    'printPlotProgress', true, ...
    'keepFiguresOpen', true, ...
    'exportPDF', true);

[lat, lon, alt] = ecef2lla_hkn(data.GroundTruth(5000:end, 3:end));
f=figure; geoscatter(lat, lon, 10, 'k', 'filled');

saveFig(f, 'filepath', path, 'filename', ['Fig_Trajectory_Map_' filenameFig], ...
    'printPlotProgress', true, ...
    'keepFiguresOpen', true, ...
    'exportPDF', true);


%% Save scenario

GroundTruth.time = (0:nEpochs-1).' * dt;
GroundTruth.position = data.GroundTruth(epochs, 3:end);

codeObs = tmpCodeCorr(epochs, 1:nSatTotal); 
satPos_X = data.SV_PosX(epochs, 1:nSatTotal);
satPos_Y = data.SV_PosY(epochs, 1:nSatTotal);
satPos_Z = data.SV_PosZ(epochs, 1:nSatTotal);
satId = satIdTmp(epochs, 1:nSatTotal);
nSat = nSatTmp(epochs, 1);

tropoCorr = data.troposphere_m(epochs, :);
ionoCorr = data.ionosphere_delay_m(epochs, :, 1);
svClkOff = data.svClkOff(epochs, :);

sppSolution = sppSolutionTmp(epochs,:);

save("dataset_Munich_DOY188_2026_Car_nEpochs_4000.mat", 'codeObs', 'satPos_X', 'satPos_Y', 'satPos_Z', 'satId', 'nSat', 'sppSolution', 'GroundTruth')
% save("data\real\berlin_waters_scene03_nEpochs_1639.mat", 'codeObs', 'satPos_X', 'satPos_Y', 'satPos_Z', 'satId', 'nSat', 'sppSolution', 'GroundTruth')

