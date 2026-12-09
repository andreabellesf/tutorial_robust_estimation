# Robust estimation toolbox for satellite-based navigation in MATLAB

### Code repository

This repository provides a MATLAB-based experimental framework for understanding, implementing, and benchmarking robust state estimation techniques under model mismatch through Global Navigation Satellite System (GNSS) positioning examples.

The framework considers a non-linear estimation problem using single-frequency pseudorange observations from multiple GNSS constellations. It supports both **real-world GNSS datasets** and **controlled synthetic scenarios**, enabling the evaluation of positioning accuracy, robustness against outliers, and consistency of the estimators.

The repository accompanies the article **Fighting the Mismatch: A Tutorial on Robust Estimation for Localization and Navigation** by **Andrea Bellés, Helena Calatrava, Paul Chauchat, Jordi Vilà-Valls, Pau Closas and Daniel Medina**.

https://github.com/user-attachments/assets/43928d17-bab9-4df8-bfc3-0b8a1e9e2b76

## Table of contents

- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [License and Citation](#license-and-citation)
- [Overview](#overview)
- [Experimental workflow](#experimental-workflow)
- [GNSS positioning problem](#gnss-positioning-problem)
- [Configuration](#configuration)
- [Scenario Loading and Generation](#scenario-loading-and-generation)
- [Experimental configurations](#experimental-configurations)
- [State estimation techniques](#state-estimation-techniques)
- [Monte Carlo evaluation](#monte-carlo-evaluation)
- [Performance metrics](#performance-metrics)
- [Results and visualization](#results-and-visualization)
- [Reproducibility and extensions](#reproducibility-and-extensions)

## Prerequisites

The toolbox was developed and tested using MATLAB R2024b (v24.2) with the following MathWorks toolboxes:

- Mapping Toolbox
- Statistics and Machine Learning Toolbox

Compatibility with earlier MATLAB releases has not been verified.

## Installation

1. Clone the repository:

   ```bash
   git clone https://github.com/andreabellesf/tutorial_robust_estimation.git
   ```

2. Open MATLAB and navigate to the root directory of the cloned repository:

   ```matlab
   cd('tutorial_robust_estimation/')
   ```

3. Add the repository and its subdirectories to the MATLAB search path:

   ```matlab
   addpath(genpath(pwd));
   ```

4. Optionally, save the MATLAB search path for future sessions:

   ```matlab
   savepath;
   ```

5. Run a scenario (see [Configuration](#configuration) below).

   ```matlab
   scenarioName = 'real_highway'; main
   ```

The toolbox is now ready to use.

## License and Citation

This toolbox is released under the MIT License. See the [LICENSE](LICENSE) file for details.

If you use this repository in your research, please cite the accompanying paper:

```bibtex
@article{robust_gnss_positioning,
  author  = {Andrea Bellés, Helena Calatrava, Paul Chauchat, Jordi Vilà-Valls, Pau Closas and Daniel Medina},
  title   = {Fighting the Mismatch: A Tutorial on Robust Estimation for Localization and Navigation},
  journal = {JOURNAL NAME},
  year    = {2027},
  doi     = {DOI}
}
```

- Paper: [publication link]
- Repository: [repository URL](https://github.com/andreabellesf/tutorial_robust_estimation)

## Overview

GNSS pseudorange measurements are susceptible to multipath, non-line-of-sight (NLOS) propagation, and other unmodeled effects that may introduce large, non-Gaussian measurement errors. Nevertheless, the scope of dealing with model mismatch is beyond dealing with non-Gaussian distributions and includes mismatch in the model or system parameters. Conventional Gaussian-based filters can be sensitive to these anomalies, motivating the use of robust estimation techniques.

The framework provides a common GNSS positioning problem for comparing five EKF-based estimators representing different robustness paradigms. Its main objectives are:

- Understing theoretical robust estimation concepts with practical GNSS applications.
- Evaluating estimators using simulated or real-world GNSS observations.
- Investigating robustness under controlled synthetic model mismatches (measurement/process noise, outlier profiles...).
- Comparing positioning accuracy and consistency of estimated state uncertainties.
- Facilitating reproducible experiments and extensions to alternative estimation techniques.

## Experimental workflow

```mermaid
flowchart TD
    A[GNSS positioning problem]
    A --> B[Real-world scenario]
    A --> C[Synthetic scenario]
    B --> B1[Satellite positions, GNSS observables, ground truth]
    C --> C1[Satellite position snapshot, synthetic trajectory, synthetic observables]
    B1 --> D0[C0: Real-world data, no additional contamination]
    C1 --> D1[C1: Nominal, Gaussian noise]
    C1 --> D2[C2: Outlier test 1, Gaussian noise + profile 1]
    C1 --> D3[C3: Outlier test 2, Gaussian noise + profile 2]
    D0 --> E[State estimation and evaluation]
    D1 --> MC[Monte Carlo realizations]
    D2 --> MC
    D3 --> MC
    MC --> E
    E --> F1[EKF]
    E --> F2[Huber R-EKF]
    E --> F3[C-EKF]
    E --> F4[VB-EKF]
    E --> F5[GMM-EKF]
    E --> F6[GMM-EM-EKF]
    E --> F7[Student-t KF]
    F1 --> G[Metrics]
    F2 --> G
    F3 --> G
    F4 --> G
    F5 --> G
    F6 --> G
    F7 --> G
    G --> H1[3D position Error/RMSE]
    G --> H2[Position NEES]
    G --> H3[...]
```

## GNSS positioning problem

Let $C$ denote the number of GNSS constellations included in the estimation problem and $M$ the number of available satellite observations at time $t$. The state vector is

$$
\mathbf{x}_t = [\mathbf{p}_t^\mathsf{T}, \mathbf{b}_t^\mathsf{T}]^\mathsf{T}\in\mathbb{R}^{3+C},
$$

where $`\mathbf{p}_t = [x_t, y_t, z_t]^{\mathsf{T}}`$ is the receiver position (e.g., in Earth-centered Earth-fixed coordinates) and $`\delta\mathbf{t}_t = [\delta t_{1,t}, \ldots, \delta t_{C,t}]^{\mathsf{T}}`$ contains constellation-specific receiver clock offsets expressed in meters. An equivalent reference-clock and inter-system-bias parameterization may also be used.

The corrected single-frequency pseudorange from satellite $s$ is modeled as

$$
\rho^{s}_{t}=\|\mathbf{p}_t-\mathbf{p}^{s}_{t}\|_2+\delta t_{c(s),t}+n^{s}_{t},\qquad m=1,\ldots,M,
$$

where $`\mathbf{p}^{s}_{t}`$ is the satellite position, $c(s)$ identifies its constellation, and $v^{s}_{t}$ is the residual measurement error. Satellite clock offsets, ionospheric and tropospheric delays, and other modeled systematic effects are assumed to have been corrected consistently with the observation model.

The nonlinear state-space representation is

$$
\mathbf{x}_{t} = f_t(\mathbf{x}_{t-1})+\mathbf{w}_{t-1}, \qquad \boldsymbol{\rho}_t=h_t(\mathbf{x}_t)+\mathbf{n}_t.
$$

The process model, process noise covariance, and nominal measurement covariance must be specified in the experiment configuration. The number of observations and satellite geometry may vary over time. Measurement redundancy and observability must be considered when estimating constellation-specific clock offsets and rejecting measurements.

## Configuration

The GNSS navigation framework is controlled through a MATLAB configuration structure (`cfg`), which contains all parameters required for scenario generation, GNSS measurement generation, navigation filtering, Monte Carlo simulations, performance evaluation, and visualization. The scenario is selected by name, without editing `main.m`. Set `scenarioName` before calling `main` (if it is not set, `main.m` uses `'real_highway'`):

```matlab
scenarioName = 'simulated_test1';
main
```

`main.m` passes the name to `selectConfig.m`, which returns the matching configuration:

| `scenarioName` | Configuration file |
|---|---|
| `'real_dlr_site'` | `real_data_scenario_1_config.m` |
| `'real_highway'` | `real_data_scenario_2_config.m` |
| `'simulated_nominal'` | `synth_data_nominal_scenario_config.m` |
| `'simulated_test1'` | `synth_data_outliers_test_1_scenario_config.m` |
| `'simulated_test2'` | `synth_data_outliers_test_2_scenario_config.m` |
| `'simulated_test3'` | `synth_data_outliers_test_3_scenario_config.m` |

To add a new scenario, create a new configuration file and add a `case` for it in `selectConfig.m`.

Each configuration file is implemented as a MATLAB function returning a configuration structure. Different simulation scenarios can therefore be defined without modifying the underlying navigation algorithms. The default configuration is defined in `defaultConfig.m`:

```matlab
cfg = defaultConfig();
```

### Configuration Structure

The configuration parameters are organized into the following substructures:

| Substructure | Description |
|---|---|
| `cfg.scenario` | Scenario identification, temporal settings, GNSS constellations, and data source. |
| `cfg.paths` | Project root and output directories. |
| `cfg.data` | Dataset identification, input filenames, and data directory. |
| `cfg.montecarlo` | Monte Carlo realizations and reproducibility. |
| `cfg.trajectory` | Ground truth trajectory, initial conditions, and process noise. |
| `cfg.noisemodel` | Nominal measurement noise model. |
| `cfg.noisemodel.outliers` | Measurement contamination and fault model. |
| `cfg.filters` | Navigation filter selection, initialization, and tuning parameters. |
| `cfg.metrics` | Performance evaluation and statistical consistency analysis. |
| `cfg.plot` | Visualization settings. |
| `cfg.save` | Result saving and figure export settings. |

### Scenario and Data Configuration

The framework supports both synthetic and real GNSS datasets. The data source is selected through `cfg.scenario.enableRealData`:

- `false`: Synthetic GNSS scenario.
- `true`: Real GNSS dataset.

The sampling interval, number of epochs, and enabled GNSS constellations are specified through `cfg.scenario` and can be independently configured for each scenario. GPS and Galileo can be enabled independently. The number of constellations (`nCons`) is derived from the corresponding flags.

The dataset is selected through `cfg.data.name`.

Available dataset examples include:

| Dataset | Data source |
|---|---|
| `opensky_2022_neustrelitz` | Satellite snapshot for synthetic scenarios |
| `Dataset_1_Munich_DOY188_2026_Car_nEpochs_2000_DLR_Site` | Real GNSS data |
| `Dataset_2_Munich_DOY188_2026_Car_nEpochs_2000_Highway` | Real GNSS data |

Input data and simulation results are organized as follows:

```text
project_root/
├── main.m
├── config/
│   └── defaultConfig.m
├── data/
│   ├── synthetic/
│   └── real/
├── src/
└── results/
    ├── synthetic/
    │   └── <scenario_name>/
    │       └── <dataset_name>/
    │           └── figures/
    └── real/
        └── <scenario_name>/
            └── <dataset_name>/
                └── figures/
```

For synthetic scenarios, satellite position and satellite information filenames are derived from the dataset identifier.

### Ground Truth Trajectory

The ground truth trajectory is configured through `cfg.trajectory`, including:

- Dynamic model.
- Initial date and time.
- Initial geodetic position.
- Initial velocity in the ENU frame.
- Initial state uncertainties.
- Motion process noise.
- Receiver clock process noise.

The following dynamic model identifiers are defined:

| Identifier | Dynamic model |
|---|---|
| `"constant_velocity"` | Constant velocity (CV) |
| `"constant_acceleration"` | Constant acceleration (CA) |

> **Note:** Constant acceleration parameters are included in the configuration template, but acceleration initialization is not yet implemented.

The initial conditions follow the conventions below:

| Parameter | Input format | Units |
|---|---|---|
| `initialDate` | `[year month day hour minute second]` | Date vector |
| `initialPosition` | `[latitude longitude height]` | deg, deg, m |
| `initialVelocity` | `[vEast vNorth vUp]` | m/s |
| `initialAcceleration` | `[aEast aNorth aUp]` | m/s² |

The initial geodetic position is specified as latitude, longitude, and ellipsoidal height, whereas the initial velocity is expressed in the local East-North-Up (ENU) coordinate frame. 

Initial state uncertainties are specified as scalar standard deviations.

Spatial process noise standard deviations (`accSigma`, `jerkSigma`) can be specified as scalars or as three-element column vectors:

```matlab
[sigmaEast; sigmaNorth; sigmaUp]
```

Receiver clock offsets are expressed in meters.

### Measurement Noise and Outlier Configuration

Nominal pseudorange measurement noise is configured through `cfg.noisemodel`.

The currently supported nominal noise distribution is Gaussian, with standard deviation `stdObs` expressed in meters.

Measurement contamination is configured independently through
`cfg.noisemodel.outliers`.

The supported outlier distributions are:

- `"gaussian"`: Gaussian distribution.
- `"laplacian"`: Laplace distribution.
- `"student-t"`: Student's t-distribution.

Measurement contamination is configured through `cfg.noisemodel.outliers`.

Let K denote the number of contamination intervals:

| Parameter | Description | Input format |
|---|---|---|
| `enabled` | Enable measurement contamination | Logical scalar |
| `times` | Contamination intervals [s] | K x 2 matrix |
| `type` | Outlier distribution | String scalar |
| `epsilon` | Contamination ratio | Scalar or K x 1 vector |
| `mu` | Outlier distribution mean [m] | Scalar or K x 1 vector |
| `alpha` | Variance inflation factor | Scalar or K x 1 vector |
| `dof` | Student's t degrees of freedom | Scalar or K x 1 vector |

Contamination intervals are specified in seconds relative to the initial scenario epoch.

Scalar parameters specify common values across all intervals, whereas vector parameters specify interval-dependent values.

Example:

```matlab
cfg.noisemodel.outliers.enabled = true;
cfg.noisemodel.outliers.times = [300 500;
                                600 700];

cfg.noisemodel.outliers.type = "gaussian";
cfg.noisemodel.outliers.epsilon = [0.10; 0.30];
cfg.noisemodel.outliers.mu = [0; 0];
cfg.noisemodel.outliers.alpha = [100; 100];
```

In this example, two contamination intervals are defined, with contamination ratios of 10% and 30%, respectively, and an outlier standard deviation of 10 m.

The measurement noise distribution is represented by the contamination model

$$
p(e) = (1-\epsilon)p_{\mathrm{nom}}(e) + \epsilon p_{\mathrm{out}}(e),
$$

where:

- $\epsilon$ is the contamination ratio satisfying $0 \leq \epsilon \leq 1$.
- $p_{\mathrm{nom}}$ is the nominal noise distribution.
- $p_{\mathrm{out}}$ is the outlier noise distribution.

The outlier variance is defined relative to the nominal measurement noise variance:

$$
\sigma_{\mathrm{out}}^2 =
\alpha \sigma_{\mathrm{nom}}^2,
\qquad \alpha \geq 1.
$$

For Student's t-distributed outliers, the degrees of freedom must be greater than two to ensure finite variance. 

A contamination ratio of zero corresponds to nominal measurements, whereas a contamination ratio of one corresponds to complete measurement contamination within the specified interval.

### Navigation Filter Configuration

The navigation filters being evaluated are selected through `cfg.filters.enabled`. Their corresponding display names are specified through `cfg.filters.names`.

The available navigation filters are:

| Identifier | Display name | Description |
|---|---|---|
| `EKF` | EKF | Extended Kalman filter |
| `Huber` | R-EKF | Huber-based robust EKF (R-EKF) |
| `CEKF` | C-EKF | Consensus-based (RANSAC) EKF (C-EKF) |
| `VBKF` | V-EKF | Variational Bayesian-based EKF (V-EKF) |
| `GMM` | GMM-EKF | Gaussian mixture model EKF (GMM-EKF) |
| `GMMEM` | GMM-EM-EKF | Adaptive Gaussian mixture model extended Kalman filter (parameter estimation via EM) (GMM-EM-EKF) |
| `StudentT` | Student-t KF | Student-t noise Kalman filter solved with variational Bayes (Student-t KF) |

The robust filter configuration includes the following loss functions:

- Huber
- Tukey
- Cauchy
- Geman-McClure
- Welsch

Example:

```matlab
cfg.filters.enabled = { ...
    'EKF', ...
    'Huber', ...
    'CEKF', ...
    'VBKF', ...
    'GMM', ...
    'GMMEM', ...
    'StudentT'};

cfg.filters.names = { ...
    'EKF', ...
    'R-EKF', ...
    'C-EKF', ...
    'V-EKF', ...
    'GMM-EKF', ...
    'GMM-EM-EKF', ...
    'Student-t KF'};
```

The filter identifiers and display names must have the same number of elements and follow the same ordering. The corresponding filter identifiers must be supported by the filter execution function.

All filters are run by a single function, `runKF.m`, which implements the common time loop (satellite selection, filters initialization, prediction, estimation errors and NEES). Only the measurement update depends on the filter identifier:

| Identifier | Update function |
|---|---|
| `EKF` | `updateEKF` |
| `Huber` (and the other robust losses) | `updateRKF` |
| `CEKF` | `updateCEKF` (snapshot RANSAC + EKF update with the inliers) |
| `VBKF` | `updateVBKF` |
| `GMM` | `updateGMM` |
| `GMMEM` | `updateGMMEM` (GMM update + online EM step; initial state from `initGMMEM`) |
| `StudentT` | `updateStudentT` |

A new filter is added by writing its update function and adding the corresponding `case` in `runKF.m`.

Common filter parameters include:

- Assumed dynamic model.
- Initial state uncertainties.
- Assumed process noise.
- Assumed measurement noise.

Algorithm-specific tuning parameters are organized into dedicated substructures.

| Substructure | Description |
|---|---|
| `cfg.filters.rkf` | Robust loss tuning constants and iterative estimation parameters. |
| `cfg.filters.cekf` | Reference solution, RANSAC, inlier classification, and refinement parameters. |
| `cfg.filters.vbkf` | Variational inference, convergence, inlier classification, and Beta prior parameters. |
| `cfg.filters.gmm` | Fixed two-component Gaussian mixture parameters. |
| `cfg.filters.gmmem` | Initial mixture parameters, online EM adaptation, and regularization constraints. |
| `cfg.filters.studentt` | Degrees of freedom, scale, and variational Bayes iteration parameters. |

#### True and Assumed Models

The true system parameters and the models assumed by the navigation filters are configured independently.

| Configuration | Responsibility |
|---|---|
| `cfg.trajectory` | True trajectory and process noise model |
| `cfg.noisemodel` | True measurement noise and contamination model |
| `cfg.filters` | Assumed dynamic and measurement noise models |

This separation enables the systematic investigation of:

- Dynamic model mismatch.
- Process noise mismatch.
- Measurement noise mismatch.
- Robustness against measurement contamination.
- Sensitivity to filter tuning parameters.

### Navigation Filter Initialization

Two initialization modes are defined through `cfg.filters.initialTrueState`:

| Value | Initialization mode |
|---|---|
| `true` | Perturbed ground truth position and velocity |
| `false` | Manually specified initial state estimates |

For ground truth-based initialization:

```matlab
cfg.filters.initialTrueState = true;

cfg.filters.initPosSigma = 30;
cfg.filters.initVelSigma = 2;
cfg.filters.initClkSigma = 1e5;
```

The initial position and velocity estimates are generated by perturbing the corresponding ground truth states according to the specified initial standard deviations.

This mode is intended for controlled performance evaluation when ground truth states are available.

For manual initialization:

```matlab
cfg.filters.initialTrueState = false;

cfg.filters.initialPosition = [0 0 0];
cfg.filters.initialVelocity = [0 0 0];
```

The manually specified initial states must be expressed in the Cartesian coordinate frame used by the navigation filter. The values above are just an example.

The initial constellation-specific clock offsets are configured independently through `cfg.filters.initialClkOffset`, with dimensions `nCons x 1`.

### Monte Carlo Configuration

The Monte Carlo simulation is configured through `cfg.montecarlo`.

Example:

```matlab
cfg.montecarlo.numRuns = 20;
cfg.montecarlo.baseSeed = 1000;
cfg.montecarlo.showProgress = true;
```

The recommended Monte Carlo simulation design uses a common ground truth scenario and independently generated stochastic realizations for each Monte Carlo run. Within each Monte Carlo run, all navigation filters should receive identical GNSS measurements and initial state estimates
to ensure a fair performance comparison.

The configuration file should contain deterministic parameters describing the stochastic models rather than individual random realizations. Random quantities should be generated during scenario generation
or Monte Carlo realization generation.

Separate random seeds are specified for scenario generation and Monte Carlo simulations to support reproducibility.

### Performance Evaluation

Performance evaluation is configured through `cfg.metrics`. The available performance metrics include

- Root mean squared error (RMSE).
- Normalized estimation error squared (NEES).
- Average normalized estimation error squared (ANEES).

Example:

```matlab
cfg.metrics.computeRMSE = true;
cfg.metrics.computeNEES = true;
cfg.metrics.alpha = 0.05;
```

The significance level for statistical consistency evaluation is specified through `cfg.metrics.alpha`. The default value of 0.05 corresponds to a 95% confidence level.

### Visualization and Result Export

Visualization options are specified through `cfg.plot`, including scenario, Monte Carlo, performance metric, position, velocity, and residual visualization.

Result saving and figure export are controlled through `cfg.save`, including PDF and SVG export, PNG resolution, progress reporting, and figure visibility after export.

### Defining a New Simulation Scenario

A new simulation scenario can be created by adapting an existing configuration file or overriding the parameters of a common default configuration.

The recommended procedure is:

1. Select the data source and GNSS constellations.
2. Define the sampling interval and number of epochs.
3. Configure the ground truth trajectory.
4. Configure the nominal measurement noise.
5. Define the measurement contamination model.
6. Select the navigation filters and their tuning parameters.
7. Specify the number of Monte Carlo realizations.
8. Configure performance metrics, visualization, and export settings.

The underlying simulation and filtering functions should not need to be modified when changing configuration parameters supported by the framework.

Another alternative is to define a scenario-specific configuration function.

For example:

```matlab
function cfg = syntheticOutliersConfig()

% Load default configuration
cfg = defaultConfig();

% Scenario and dataset
cfg.scenario.name = 'outliers_test_1';
cfg.scenario.enableRealData = false;
cfg.data.name = 'opensky_2022_neustrelitz';

% Monte Carlo configuration
cfg.montecarlo.numRuns = 100;

% Measurement contamination
cfg.noisemodel.outliers.enabled = true;
cfg.noisemodel.outliers.type = "gaussian";
cfg.noisemodel.outliers.epsilon = [0.30; 0.30];
cfg.noisemodel.outliers.mu = [7.5; 7.5];
cfg.noisemodel.outliers.alpha = [10; 10];

% Update dependent filenames
cfg.data.satPosFile = strcat( ...
    cfg.data.name, '_satellite_positions');

cfg.data.satInfoFile = strcat( ...
    cfg.data.name, '_satellite_information');

% Update dependent output directories
cfg.paths.results = fullfile(cfg.paths.root, ...
    'results', 'synthetic', ...
    cfg.scenario.name, cfg.data.name);

cfg.paths.figures = fullfile(cfg.paths.results, 'figures');

end
```

**Important:** Configuration parameters derived from other fields must be updated after scenario-specific overrides. This includes constellation counts, filter dimensions, satellite filenames, initial clock vectors, minimum consensus subset sizes, and input/output directories.

### Parameter Conventions

Unless otherwise specified, physical quantities are expressed in SI units.

| Quantity | Unit |
|---|---|
| Time | s |
| Cartesian position | m |
| Latitude and longitude | deg |
| Ellipsoidal height | m |
| Velocity | m/s |
| Acceleration | m/s² |
| Jerk | m/s³ |
| Receiver clock offset | m |
| Pseudorange measurement noise | m |
| Contamination ratio | Dimensionless |
| Variance inflation factor | Dimensionless |
| Robust loss tuning constants | Dimensionless |

The coordinate frames, parameter dimensions, supported options, default values, and algorithm-specific tuning parameters are documented in the corresponding MATLAB configuration files. For a complete parameter reference, including default values, supported options, input formats, and algorithm-specific
settings, refer to `defaultConfig.m`.

## Scenario Loading and Generation

Depending on the selected data source, the scenario is either loaded from an existing GNSS dataset or generated synthetically dpeending on `cfg.scenario.enableRealData`.

Both functions return a common `scenario` structure, providing a consistent interface for the subsequent measurement generation, navigation filtering, and performance evaluation.

### Real-world scenario

The real-world branch uses GNSS observations collected under actual operating conditions and are loaded using `loadScenario()`. The function loads a MATLAB data file (`.mat`) containing the required ground truth information, recorded GNSS measurements, satellite positions, and satellite information.

Considering $T$ timestamps and $N$ total number of satellites (GPS+GAL)

| Input | Description |
|---|---|
| Epochs | Measurement timestamps [T x 1] |
| Satellite positions X | Satellite coordinate X associated with each observation [T x N] |
| Satellite positions Y | Satellite coordinate Y associated with each observation [T x N] |
| Satellite positions Z | Satellite coordinate Z associated with each observation [T x N] |
| GNSS observables | Corrected single-frequency pseudoranges [T x N] |
| Satellite identifiers | Satellite and constellation associations for each observation [T x N] |
| Number of visible satellites | Number of satellites associated with each observation  [T x 1] |
| Ground truth | Time-aligned reference receiver trajectory |

The scenario loading procedure consists of the following steps:

1. Load the scenario data from the selected dataset.
2. Construct the scenario time vector.
3. Extract the ground truth position, velocity, and receiver
   clock offsets.
4. Construct the reference state vector for performance evaluation.
5. Extract the recorded pseudorange measurements and corresponding
   satellite information.

The reference state is constructed as:

```matlab
scenario.truth.x = [scenario.truth.position, ...
                    scenario.truth.velocity, ...
                    scenario.truth.clk];
```

The recorded GNSS measurements and satellite information are extracted from the loaded dataset and stored as

```matlab
scenario.gnss.truePseudorange
scenario.gnss.satPosX
scenario.gnss.satPosY 
scenario.gnss.satPosZ 
scenario.gnss.nSat 
scenario.gnss.satId 
```

The input dataset must contain sufficient epochs and all required ground truth and GNSS observation fields.

No additional noise or artificial outliers are injected. Existing measurement errors, including naturally occurring anomalies, are retained. The term real-world therefore does not imply Gaussian or outlier-free observations.

### Synthetic scenario

Synthetic observations are generated using a snapshot of GNSS satellite positions and a prescribed receiver trajectory using `generateScenario()`. The workflow consists of defining the true receiver position and clock states, computing ideal pseudoranges using the measurement model previously presented, and adding the configured measurement errors.

The synthetic branch provides known state truth and controlled measurement error conditions. A fixed satellite snapshot simplifies geometry and does not reproduce all time-varying propagation or orbital effects of real-world data.

## Experimental configurations

| ID | Configuration | Data source | Added Gaussian noise | Added outliers |
|---|---|---|---|---|
| `real_data_scenario_1_config` | Real-world | Real - Scenario 1 | No | No |
| `real_data_scenario_2_config` | Real-world | Real - Scenario 2 | No | No |
| `synth_data_nominal_scenario_config` | Nominal | Synthetic | Yes | No |
| `synth_data_outliers_test_1_scenario_config` | Outlier test 1 | Synthetic | Yes | Profile 1 |
| `synth_data_outliers_test_2_scenario_config`| Outlier test 2 | Synthetic | Yes | Profile 2 |
| `synth_data_outliers_test_3_scenario_config`| Outlier test 2 | Synthetic | Yes | Profile 3 |

`synth_data_nominal_scenario_config` establishes a nominal Gaussian benchmark. `synth_data_outliers_test_X_scenario_config` retain the nominal noise model and introduce two distinct outlier profiles. The actual profile definitions should be documented in the configuration files, including amplitude or distribution, occurrence rate, affected satellites, temporal duration, and any correlation structure. No particular profile characteristics are assumed here. 

## State estimation techniques

| Estimator | Robustness paradigm | Principle |
|---|---|---|
| Conventional EKF | Gaussian filtering | Nominal covariance-based measurement weighting |
| Huber M-EKF | M-estimation | Residual-dependent downweighting using Huber loss |
| GMM / heavy-tailed EKF | Non-Gaussian modeling | Measurement update based on a Gaussian mixture or heavy-tailed noise model |
| Student-t KF | Heavy-tailed modeling (variational Bayes) | Per-satellite weights that inflate the noise variance of large residuals |
| RANSAC-EKF | Consensus | Identification of a consistent subset of observations |
| Probabilistic outlier detection EKF | Probabilistic inference | Measurement reliability assessment using outlier probabilities |

The conventional EKF provides the reference baseline. The robust variants address anomalous observations through different measurement-update strategies. For a meaningful comparison, use common data, initialization, process models, and nominal noise assumptions wherever applicable, while documenting estimator-specific tuning parameters.

## Monte Carlo evaluation

For synthetic configurations, repeat the experiment over $L$ Monte Carlo realizations. Within each realization, generate the measurement sequence once and provide the same sequence to all five estimators. Store estimated states and covariance matrices at each epoch, together with the corresponding truth and measurement configuration.

Use reproducible random seeds and document any estimator-internal randomness (e.g., RANSAC sampling). Real-world data can be evaluated directly; repeated runs on the same recorded observations do not constitute independent measurement-noise realizations. If stochastic estimators are repeated on real data, report this distinction explicitly.

## Performance metrics

Let $K$ denote the number of evaluated epochs, $L$ the number of realizations, $`\widehat{\mathbf{x}}_t^{(\ell)}`$ the estimated state, and $`\mathbf{P}_t^{(\ell)}`$ its estimated error covariance.

### 3D positioning RMSE

The epoch-wise RMSE is

$$
\mathrm{RMSE}_{3D}(k)=\sqrt{\frac{1}{L}\sum_{\ell=1}^{L}\|\widehat{\mathbf{p}}_t^{(\ell)}-\mathbf{p}_t^{\mathrm{true}}\|_2^2}.
$$

The aggregate RMSE is

$$
\mathrm{RMSE}_{3D}=\sqrt{\frac{1}{LK}\sum_{\ell=1}^{L}\sum_{k=1}^{K}\|\widehat{\mathbf{p}}_t^{(\ell)}-\mathbf{p}_t^{\mathrm{true}}\|_2^2}.
$$

Results are expressed in meters. For real data, use the reference trajectory and set $L=1$ for a single evaluation. Report missing or failed solutions and the evaluation epoch selection so that RMSE comparisons remain meaningful.

### Position consistency

Compare each position-component estimation error with its covariance-derived uncertainty bounds, for example $`\pm 3\sqrt{[\mathbf{P}_{p,t}]_{ii}}`$, where $`\mathbf{P}_{p,t}`$ is the position covariance submatrix. These are marginal uncertainty bounds, not a joint 3D confidence region. Under calibrated Gaussian errors, the nominal marginal coverage is approximately 99.73%.

### Full-state consistency

Apply the same component-wise analysis to all state elements, including receiver clock offsets. This assesses uncertainty calibration beyond positioning accuracy. Full-state truth is required.

### Normalized estimation error squared (NEES)

Define the state estimation error as $`\mathbf{e}_t^{(\ell)}=\widehat{\mathbf{x}}_t^{(\ell)}-\mathbf{x}_t^{\mathrm{true}}`$. The NEES is

$$
\epsilon_t^{(\ell)}=(\mathbf{e}_t^{(\ell)})^\mathsf{T}(\mathbf{P}_t^{(\ell)})^{-1}\mathbf{e}_t^{(\ell)}.
$$

The average NEES (ANEES) is

$$
\overline{\epsilon}_t=\frac{1}{L}\sum_{\ell=1}^{L}\epsilon_t^{(\ell)}.
$$

For a calibrated Gaussian estimator with independent realizations and a fixed state dimension $n_x=3+C$, the expected ANEES is $n_x$. A pointwise confidence interval at significance level $\alpha$ is

$$
\left[\frac{\chi^2_{Ln_x,\alpha/2}}{L},\frac{\chi^2_{Ln_x,1-\alpha/2}}{L}\right].
$$

Values above the upper bound indicate potential overconfidence; values below the lower bound indicate potentially conservative uncertainty estimates. Under non-Gaussian conditions, these bounds are nominal references rather than guaranteed exact confidence limits. Use the actual state dimension if it changes. Position-only NEES is obtained using the position error and its covariance submatrix, with dimension three.

| Metric | Real-world | Synthetic |
|---|---|---|
| 3D position RMSE | Yes | Yes |
| Position consistency | Yes | Yes |
| Full-state consistency | If full-state truth is available | Yes |
| Position NEES | Yes | Yes |
| Full-state NEES | If full-state truth is available | Yes |

## Results and visualization

The evaluation is intended to provide the following outputs:

- Satellite skyplot illustrating the observation geometry.
- Geographic map showing the reference receiver trajectory and, where useful, estimated trajectories.
- 3D positioning RMSE over time and aggregate comparisons.
- Position and full-state error plots with covariance-derived uncertainty bounds.
- NEES or ANEES curves with nominal consistency reference bounds.

Suggested figure references (add after exporting the actual figures):

<!--
![Satellite skyplot](figures/skyplot.png)
![Real-world trajectory](figures/trajectory.png)
![Positioning RMSE](figures/positioning_rmse.png)
![Position consistency](figures/position_consistency.png)
![Full-state consistency](figures/full_state_consistency.png)
![NEES](figures/nees.png)
-->

No numerical performance ranking is asserted here. The relative performance of the estimators depends on the measurement contamination, satellite geometry, measurement redundancy, process model, and tuning parameters.

## Reproducibility and extensions

For each published experiment, record the repository version or commit, MATLAB release, dataset version, configuration, random seeds, Monte Carlo count, estimator parameters, and evaluation epoch selection. Save the estimated states, covariance matrices, and metrics to permit independent post-processing.

The modular framework can be extended by introducing new GNSS datasets, receiver trajectories, measurement noise distributions, outlier profiles, state-space models, or robust filtering techniques. New estimators should return comparable state estimates and uncertainty information where available.
