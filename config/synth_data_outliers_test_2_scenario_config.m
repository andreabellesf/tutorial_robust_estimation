function cfg = synth_data_outliers_test_2_scenario_config()
% synth_data_outliers_test_2_scenario_config:    Define the default configuration for the simulation of the
%                                           GNSS navigation tutorial using sythetic data generated during the simlation.
%                                           In this config file, additive zero-mean Gaussian noises is affecting the true
%                                           GNSS code measurements as well
%                                           as outliers according to the config below.
%
%   cfg = synth_data_outliers_test_2_scenario_config() returns the configuration structure containing
%   all parameters required for:
%
%       - Scenario definition
%       - Data loading and management
%       - Ground truth trajectory generation
%       - GNSS measurement and fault generation
%       - Navigation filter configuration
%       - Monte Carlo simulation
%       - Performance evaluation
%       - Visualization and result export
%
% Outputs:
%   cfg - Configuration structure
%
% Notes:
%   All physical quantities are expressed in SI units unless otherwise
%   specified. Receiver clock offsets are expressed in meters.
%   Scenario-specific configurations can override the default parameters.

%% Scenario configuration

% Scenario identification
% Examples:
%   - 'nominal'
%   - 'test_1'
%   -  ....
cfg.scenario.name = 'outliers_test_2';  % Replace for the desired name for the scenario

% Reproducibility
cfg.scenario.randomSeed = 42;          % Nonnegative integer

% Temporal configuration
cfg.scenario.dt      = 1;              % Sampling interval [s], scalar > 0
cfg.scenario.nEpochs = 1000;           % Number of epochs, positive integer

% GNSS constellation configuration
cfg.scenario.enableGPS = true;         % Enable GPS     [logical]
cfg.scenario.enableGAL = true;         % Enable Galileo [logical]

% Number of enabled GNSS constellations
cfg.scenario.nCons = nnz([cfg.scenario.enableGPS, ...
                          cfg.scenario.enableGAL]);   % nnz: number of non-zeros (counts enabled constellations)

% Data source
%   false : Synthetic GNSS data
%   true  : Real GNSS data
cfg.scenario.enableRealData = false;


%% File names and directories

% Determine project root directory
configDir = fileparts(mfilename('fullpath'));
cfg.paths.root = fileparts(configDir);

% Dataset identification
    % Valid examples:
    %   - 'Dataset_1_Munich_DOY188_2026_Car_nEpochs_2000_DLR_Site' (real data)
    %   - 'Dataset_2_Munich_DOY188_2026_Car_nEpochs_2000_Highway' (real data)
    %   - 'opensky_2022_neustrelitz' (snapshot, used for synthetic)
cfg.data.name = 'opensky_2022_neustrelitz';              % Dataset name [char/string]

% Synthetic data filenames (only for synthetic case, otherwise is not used)
cfg.data.satPosFile  = [cfg.data.name '_satellite_positions']; % ECEF coordinates 
% cfg.data.satPosFile  = [cfg.data.name '_satellite_positions_enu']; % ENU coordinates 
cfg.data.satInfoFile = [cfg.data.name '_satellite_information'];

% Determine data source directory
if cfg.scenario.enableRealData
    
    cfg.data.path = fullfile(cfg.paths.root,'data','real');
    
    % Output directory for saving results in a mat file
    cfg.paths.results = fullfile(cfg.paths.root, 'results', 'real', ...
                                    cfg.scenario.name, cfg.data.name);
else
    
    cfg.data.path = fullfile(cfg.paths.root,'data','synthetic');
        
    % Output directory for saving results in a mat file
    cfg.paths.results = fullfile(cfg.paths.root, 'results', 'synthetic', ...
                                    cfg.scenario.name, cfg.data.name);
end

% Output directory for saving figures 
cfg.paths.figures = fullfile(cfg.paths.results,'figures');


%% Monte Carlo configuration

% Number of independent Monte Carlo realizations
cfg.montecarlo.numRuns = 2;            % Positive integer

% Base random seed for Monte Carlo realizations
cfg.montecarlo.baseSeed = 1000;         % Nonnegative integer

% Display Monte Carlo execution progress
cfg.montecarlo.showProgress = true;    % Logical scalar


%% Ground truth trajectory

% Trajectory dynamic model
% Supported options:
%   "constant_velocity"     : Position and velocity states
%   "constant_acceleration" : Position, velocity and acceleration states
cfg.trajectory.type = "constant_velocity";

% Initial date and time
% Format: [year, month, day, hour, minute, second]
cfg.trajectory.initialDate = [2022 12 13 9 0 0];

% Initial geodetic position
% Format: [latitude, longitude, height]
% Units:  [deg, deg, m]
% Example: [53.3295056 13.0717511 10]
cfg.trajectory.initialPosition = [0 0 0];

% Initial velocity in the ENU frame
% Format: [vEast vNorth vUp]
% Units:  [m/s]
cfg.trajectory.initialVelocity = [0 0 0];

% Initial acceleration in the ENU frame (CA model only) (not implemented)
% Format: [aEast aNorth aUp]
% Units:  [m/s^2]
cfg.trajectory.initialAcceleration = [0 0 0];


%% Ground truth state initialization

% Initial state uncertainty
cfg.trajectory.initPosSigma = 30;      % Position std     [m]
cfg.trajectory.initVelSigma = 2;       % Velocity std     [m/s]
cfg.trajectory.initAccSigma = 0.1;     % Acceleration std [m/s^2]
cfg.trajectory.initClkSigma = 1e5;     % Clock offset std [m]

% Initial standard deviations are assumed identical across the
% corresponding spatial components or constellation clock states.


%% Ground truth process noise

% Acceleration process noise (CV model)
% Format: scalar or [sigmaEast; sigmaNorth; sigmaUp]
% Units:  [m/s^2]
cfg.trajectory.accSigma = [0.1;0.1;0.1];

% Jerk process noise (CA model)
% Format: scalar or [sigmaEast; sigmaNorth; sigmaUp]
% Units:  [m/s^3]
cfg.trajectory.jerkSigma = [0.01;0.01;0.01];

% Clock process noise
% Identical standard deviation for all constellation clock states
cfg.trajectory.clkSigma = 1;           % [m/s]


%% Nominal measurement noise

% Enable synthetic measurement noise generation
cfg.noisemodel.enabled = true;

% Nominal noise distribution
% Supported options:
%   "gaussian"  : Gaussian distribution
cfg.noisemodel.type = "gaussian";

% Nominal pseudorange measurement noise standard deviation
cfg.noisemodel.stdObs = 1;              % [m], scalar > 0


%% Measurement fault and outlier configuration

% Enable measurement contamination
cfg.noisemodel.outliers.enabled = true;

% Outlier occurrence intervals
% Format: [startTime, endTime] for each interval
% Dimensions: [nIntervals x 2]
% Units: [s], relative to the initial scenario epoch
cfg.noisemodel.outliers.times = [300 500;
                                600 700];

% Outlier noise distribution
% Supported options:
%   "gaussian"
%   "laplacian"
%   "student-t"
cfg.noisemodel.outliers.type = "gaussian";

% Contamination ratio
% Format: scalar or [nIntervals x 1]
% Range: [0,1]
% A scalar applies the same ratio to all intervals.
cfg.noisemodel.outliers.epsilon = [0.10;0.30];

% Outlier distribution mean (measurement bias)
% Format: scalar or [nIntervals x 1]
% Units: [m]
cfg.noisemodel.outliers.mu = [0;0];

% Outlier variance inflation factor
% Format: scalar or [nIntervals x 1]
% Range: alpha >= 1
%
% Outlier variance:
%   sigmaOutlier^2 = alpha * stdObs^2
cfg.noisemodel.outliers.alpha = [100;100];

% Degrees of freedom for Student's t-distributed outliers
% Format: scalar or [nIntervals x 1]
% Range: dof > 2
cfg.noisemodel.outliers.dof = 5;


%% Navigation filter selection

% Enabled navigation filters
% Each entry must correspond to an implemented filtering algorithm.
%
% Available filter identifiers:
%   'EKF'   : Extended Kalman filter
%   'Huber' : Huber-based robust extended Kalman filter
%   'CEKF'  : Consensus extended Kalman filter
%   'VBKF'  : Variational Bayesian Kalman filter
%   'GMM'   : Gaussian mixture model Kalman filter
%   'GMMEM' : Adaptive Gaussian mixture model Kalman filter (parameter estimation using EM)
%   'StudentT' : Student-t Kalman filter (variational Bayes)
%
% Available robust loss functions:
%   'Huber', 'Tukey', 'Cauchy', 'GemanMcClure', 'Welsch'

cfg.filters.enabled = { ...
    'EKF', ...
    'Huber', ...
    'CEKF', ...
    'VBKF', ...
    'GMM', ...
    'GMMEM', ...
    'StudentT'};

% Filter display names used in figures and performance summaries
% Must follow the same order as cfg.filters.enabled.
cfg.filters.names = { ...
    'EKF', ...
    'R-EKF', ...
    'C-EKF', ...
    'V-EKF', ...
    'GMM-EKF', ...
    'GMM-EM-EKF', ...
    'Student-t KF'};


%% Common navigation filter configuration

% Simulation dimensions
cfg.filters.nEpochs = cfg.scenario.nEpochs;
cfg.filters.nCons   = cfg.scenario.nCons;
cfg.filters.dt      = cfg.scenario.dt;

% Assumed pseudorange measurement noise standard deviation
cfg.filters.stdObs = 1;                % [m]

% Assumed trajectory dynamic model
% May differ from the ground truth trajectory model to investigate
% dynamic model mismatch.
cfg.filters.trajectory.type = "constant_velocity";


%% Navigation filter state initialization

% Initial state uncertainty
cfg.filters.initPosSigma = 30;         % Position std     [m]
cfg.filters.initVelSigma = 2;          % Velocity std     [m/s]
cfg.filters.initAccSigma = 0.1;        % Acceleration std [m/s^2]
cfg.filters.initClkSigma = 1e5;        % Clock offset std [m]

% Initial state means
% Position must be expressed in the Cartesian frame used by the filter.
% If initialTrueState enabled (true) , it extracts initial ground truth states
% and generates perturbed initial position and velocity
cfg.filters.initialTrueState    = true; 

cfg.filters.initialPosition     = [0;0;0];  % [m]       used if initialTrueState = false
cfg.filters.initialVelocity     = [0;0;0];  % [m/s]     used if initialTrueState = false
cfg.filters.initialAcceleration = [0;0;0];  % [m/s^2]   used if initialTrueState = false

% Initial constellation clock offsets
% Dimensions: [nCons x 1]
cfg.filters.initialClkOffset = zeros(cfg.filters.nCons,1);


%% Navigation filter process noise

% Assumed acceleration process noise (CV model)
% Format: scalar or [sigmaEast; sigmaNorth; sigmaUp]
% Units: [m/s^2]
cfg.filters.accSigma = [0.1;0.1;0.1];

% Assumed jerk process noise (CA model)
% Format: scalar or [sigmaEast; sigmaNorth; sigmaUp]
% Units: [m/s^3]
cfg.filters.jerkSigma = [0.01;0.01;0.01];

% Assumed clock process noise standard deviation
cfg.filters.clkSigma = 1;              % [m/s]


%% Robust extended Kalman filter (R-EKF)

% Robust loss function tuning constants
% All tuning constants are dimensionless positive scalars.
cfg.filters.rkf.cHuber = 1.345;
cfg.filters.rkf.cTukey = 4.6851;

% Optional tuning constants for additional robust loss functions
cfg.filters.rkf.cCauchy       = 2.3849;
cfg.filters.rkf.cGemanMcClure = 1.0;
cfg.filters.rkf.cWelsch       = 2.9846;


% Maximum number of robust estimation iterations
cfg.filters.rkf.maxIter = 20;

% State convergence tolerance
cfg.filters.rkf.stateTol = 1e-7;


%% Consensus Extended Kalman filter (C-EKF)

% Reference solution used for consensus estimation
% Supported options:
%   'prediction' : Predicted Kalman filter state
%   'spp'        : Single-point positioning solution
cfg.filters.cekf.reference = 'spp';

% Maximum number of RANSAC iterations
cfg.filters.cekf.maxIter = 500;

% Desired probability of obtaining an uncontaminated subset
% Range: (0,1)
cfg.filters.cekf.probConfidence = 0.99;

% Assumed prior probability of an outlier
% Range: [0,1)
cfg.filters.cekf.priorProbOutlier = 0.5;

% Minimum number of observations in a candidate subset
cfg.filters.cekf.minSubsetSize = 3 + cfg.filters.nCons;

% Maximum absolute normalized residual for inlier classification
% Dimensionless positive scalar
cfg.filters.cekf.inlierThreshold = 3;

% Enable consensus solution refinement
cfg.filters.cekf.ransacRefinement = false;

% Maximum number of refinement iterations
cfg.filters.cekf.maxRefinementIter = 500;


%% Variational Bayesian Extended Kalman Filter (V-EKF)

% Maximum number of variational Bayesian iterations
cfg.filters.vbkf.maxIter = 30;

% Iterative convergence tolerance
cfg.filters.vbkf.convergenceThreshold = 1e-9;

% Minimum number of inlier observations
cfg.filters.vbkf.minNumberInliner = 3;

% Inlier classification threshold
cfg.filters.vbkf.inlierThreshold = 1e-6;

% Independent Beta prior for observation validity
%
% priorMean:
%   Prior mean probability of a nominal observation.
%
% priorConcentration:
%   Sum of the Beta distribution shape parameters.
%
% Beta prior parameterization:
%   a = priorMean * priorConcentration
%   b = (1-priorMean) * priorConcentration

cfg.filters.vbkf.priorMean          = 0.95;
cfg.filters.vbkf.priorConcentration = 1;


%% Gaussian mixture model Kalman filter (GMM-EKF)

% Fixed two-component Gaussian measurement noise model
%
% Component 1: Nominal observations
% Component 2: Contaminated observations
%
% All mixture parameters must contain two elements.

% Prior mixture probabilities
% Nonnegative elements with sum equal to one
cfg.filters.gmm.weights = [0.7,0.3];

% Component means [m]
cfg.filters.gmm.means = [0,7.5];

% Component standard deviations [m]
cfg.filters.gmm.sigmas = [1,sqrt(10)];


%% Adaptive Gaussian mixture model Kalman filter (GMM-EM-EKF)

% Initial mixture probabilities
cfg.filters.gmmem.init.weights = [0.9,0.1];

% Initial component means [m]
cfg.filters.gmmem.init.means = [0,0];

% Initial component standard deviations [m]
cfg.filters.gmmem.init.sigmas = [1,10];

% Exponential forgetting factor
% Range: (0,1)
% Approximate memory length: 1/(1-forgetting)
cfg.filters.gmmem.forgetting = 0.98;

% Strength of the initial mixture parameter prior
% Expressed as an equivalent number of observations
cfg.filters.gmmem.priorStrength = 5;

% Minimum mixture component probability
% Range: (0,0.5) for a two-component mixture
cfg.filters.gmmem.piMin = 0.01;

% Minimum outlier-to-nominal variance ratio
% Range: >= 1
cfg.filters.gmmem.varMinFactor = 4;


%% Student-t Kalman filter (Student-t KF)

% Student-t measurement noise solved with variational Bayes: each satellite
% gets a weight E[lambda_i] that scales its noise variance (sigma^2/E[lambda_i])

% Degrees of freedom (heavy tails; nu -> inf gives the EKF)
cfg.filters.studentt.nu = 4;

% Scale of the Student-t [m] (nominal measurement STD)
cfg.filters.studentt.sigma = cfg.filters.stdObs;

% Maximum number of VB iterations per epoch
cfg.filters.studentt.maxIter = 10;

% Stop the VB iterations when the weights change less than this
cfg.filters.studentt.weightTol = 1e-4;


%% Performance evaluation

% Enable root mean squared error computation
cfg.metrics.computeRMSE = true;

% Enable normalized estimation error squared computation
cfg.metrics.computeNEES = true;

% Significance level for statistical consistency intervals
% Range: (0,1)
% Confidence level: 1-alpha
cfg.metrics.alpha = 0.05;


%% Visualization configuration

% Scenario visualization
cfg.plot.scenario       = true;

% Monte Carlo visualization
cfg.plot.montecarlo = false;

% Performance metric visualization
cfg.plot.metrics = true;

% Navigation solution and residual visualization
cfg.plot.position  = true;
cfg.plot.velocity  = true;
cfg.plot.residuals = true;

% Figure saving
cfg.plot.saveFigures = true;

% Figure output directory name
cfg.plot.outputFolder = "figures";


%% Result saving and figure export

% Save simulation results
cfg.save.results = true;

% Display figure generation and export progress
cfg.save.printPlotProgress = true;

% Figure export formats
cfg.save.exportPDF = false;
cfg.save.saveSVG   = false;

% Keep figures visible after export
cfg.save.keepFiguresOpen = true;

% PNG export resolution [dpi]
cfg.save.pngResolution = 180;

end