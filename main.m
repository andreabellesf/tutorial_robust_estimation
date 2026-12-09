%% Fighting the Mismatch: A Tutorial on Robust Estimation for Navigation

%**************************************************************************
% This script showcases the complete simulation workflow for the tutorial:
%
%   1. Setup configuration for the scenario and simulation 
%   2. Generate the reference scenario
%   3. Generate GNSS measurements
%   4. Run navigation filters using Monte Carlo simulation
%   5. Compute performance metrics
%   6. Plot and compare the results
%
% Implementation details are contained in the corresponding functions.
%
%--------------------------------------------------------------------------
% Date : 09-December-2026
% Author : Andrea BELLÉS (andrea.bellesferreres@dlr.de)         [1,2]
%          Helena CALATRAVA (calatrava.h@northeastern.edu)      [3]
%          Paul CHAUCHAT (paul.chauchat@lis-lab.fr)             [4]
%          Jordi VILA-VALLS (Jordi.VILA-VALLS@isae-supaero.fr)  [5]
%          Pau CLOSAS (closas@ece.neu.edu)                      [3]
%          Daniel MEDINA (daniel.ariasmedina@dlr.de)            [1]
%
% [1]   Institute of Communications and Navigation, German Aerospace Center 
%       (DLR), Neustrelitz, Germany
% [2]   Universitat Autònoma de Barcelona (UAB), Barcelona, Spain
% [3]   Northeastern University, Boston, USA
% [4]   Aix-Marseille University, Marseille, France
% [5]   ISAE-SUPAERO, University of Toulouse, Toulouse, France
%--------------------------------------------------------------------------
%
%**************************************************************************

clearvars -except scenarioName; close all; clc;   % keeps scenarioName if set before running

%%% Load files and functions in subdir
myFolder = fileparts(which(mfilename)); % Determine where your m-file's folder is.
addpath(genpath(myFolder)); % Add that folder plus all subfolders to the path.

fprintf('\n***********************************************************************\n');
fprintf('\n***** Welcome to the Tutorial on Robust Estimation for Navigation *****\n');
fprintf('\n***********************************************************************\n');

fprintf('\nRunning Main\n');
fprintf('\n--------------------------------------\n');

%% 1. Configuration

fprintf('\nSetting up cofiguration...\n');

% Scenario to run. Set it before calling main, e.g.  scenarioName = 'simulated_test1'; main
% Available: 'real_dlr_site', 'real_highway', 'simulated_nominal',
%            'simulated_test1', 'simulated_test2', 'simulated_test3'  (see selectConfig.m)
if ~exist('scenarioName', 'var')
    scenarioName = 'real_highway';     % default
end

cfg = selectConfig(scenarioName);

rng(cfg.scenario.randomSeed);

if ~exist(cfg.paths.results,'dir'), mkdir(cfg.paths.results); end
if ~exist(cfg.paths.figures,'dir'), mkdir(cfg.paths.figures); end

%% 2. Load real scenario or generate reference scenario

if cfg.scenario.enableRealData                % uses real data .mat files

    fprintf('Loading real scenario...\n');
    
    % Loads scenario from .mat files
    scenario = loadScenario(cfg.scenario, cfg.data);

else                                            % generates random scenario
    
    fprintf('Generating synthetic scenario...\n');
    
    % Generate scenario according to configation
    scenario = generateScenario(cfg.scenario, cfg.data, cfg.trajectory);

    % Generate one sample GNSS realization-specific measurement
    rng(cfg.scenario.randomSeed);
    
    sample = generateNoise( scenario, cfg.scenario.nEpochs, cfg.noisemodel);

    % Plot generated scenario
    if cfg.plot.scenario
        plotScenario(scenario, sample, cfg.scenario.nEpochs, cfg.scenario.enableRealData);
    end

end

% "scenario" should contain:
%   scenario.time
%   scenario.truth.position
%   scenario.truth.velocity
%   scenario.truth.x
%   scenario.gnss.truePseudorange 
%   scenario.gnss.satPosX 
%   scenario.gnss.satPosY 
%   scenario.gnss.satPosZ 
%   scenario.gnss.nSat 
%   scenario.gnss.satId 

%% 3. Run Monte Carlo simulation

fprintf('Running Monte Carlo simulation...\n');

[estimatesMC, metricsMC, resultsMC, samplesMC] = runMonteCarlo(scenario, cfg.montecarlo, cfg.filters, cfg.noisemodel);

%% 4. Compute performance metrics

fprintf('Computing performance metrics...\n');

metrics = computeMetrics(estimatesMC, metricsMC, cfg.scenario.nCons, cfg.metrics);

printRmseTable(metrics, cfg);

%% 5. Plot and save Montecarlo results and performance metrics

if cfg.plot.metrics
    plotMetrics(scenario, metrics, cfg);

    if ~cfg.scenario.enableRealData
        plotGmmDiagnostics(scenario, estimatesMC, resultsMC, samplesMC, cfg);
    end
end

if cfg.save.results
    filename = ['Results' '_' cfg.scenario.name '_' cfg.data.name];
    save(fullfile(cfg.paths.results, filename));
end

%% Summary

fprintf('\nSimulation complete.\n');
fprintf('Output directory: %s\n',cfg.paths.figures);
fprintf('------------------------------------------------------------\n');


