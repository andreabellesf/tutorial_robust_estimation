function trial = generateNoise(scenario, nEpochs, cfgNoise)
%--------------------------------------------------------------------------
% generateNoise:    Generates a GNSS realization-specific measurement with Gaussian noise 
%                   (if enabled) according to a contaminated model given by the noisemodel 
%                   configuration parameters and injects outlers (if enabled) to the GNSS 
%                   realization-specific measurement given by the noisemodel.outliers profile 
%                   configuration.
%
%                   The contaminated model is given by the expression: 
%
%                   n_i ~ (1 - ε) * N(0, σ²) + ε * RES_outlier(μ, κ(σ)²)
%
%                       where the outlier component RES_outlier can be Gaussian, Laplacian,
%                       or Student-t, according to config.noise.model.
%
%   Inputs:
%       scenario        - Contains time vector (.time), GroundTruth data and reference state 
%                           vector (.truth), GNSS data (.gnss) [struct]
%       nEpochs         - Selected number of epochs for the simulation [1 x 1] (double)
%       cfgNoise        - Contains configuration parameters for the nominal
%                           noise model and contaimnated one (outliers profile) [struct]
%
%   Outputs:
%       trial           - GNSS realization-specific measurement that
%                           contains additive Gaussian noise (if enabled)
%                           and outliers (if enabled)
%
%--------------------------------------------------------------------------

%% Get GNSS data and reference scenario information

trial.time = scenario.time;
trial.gnss = scenario.gnss;
pseudorange = scenario.gnss.truePseudorange;
nSatTotal = size(pseudorange, 2); % maximum number of observations

%% Get outliers profile from configuration

model = cfgNoise.type;                                   % Nominal noise distribution
sigma = cfgNoise.stdObs;                                 % GNSS code measurement noise STD [1 x 1] (double)
flagNoise = cfgNoise.enabled;                            % flag indicating whether Gaussian noise is enabled or not [1 x 1] (true or false)     
flagOut = cfgNoise.outliers.enabled;                     % flag that indicate whether outliers are enabled or not [1 x 1] (true or false)   
modelOut = cfgNoise.outliers.type;                       % outlier noise distribution model
nOutIntervals = size(cfgNoise.outliers.times, 1);        % number of time intervals affected by outliers
idxEpochsOut = cfgNoise.outliers.times;                  % epochs affected by outliers
eps = cfgNoise.outliers.epsilon;                         % contamination ratio (fraction of outliers)
muOut = cfgNoise.outliers.mu;                            % mean of outlier noise model distribution
alpha = cfgNoise.outliers.alpha;                         % variance inflation factor for outliers
dof = cfgNoise.outliers.dof;                             % degrees of freedom for Student's t-distribution

%%% If epsilon, mu and alpha are scalars while the number of time intervals
%%% with outliers (nOutIntervals) is > 1, then the same values are repeated
%%% by default to all the intervals
if size(eps, 1) ~= nOutIntervals
    eps = repmat(eps, [nOutIntervals 1]);
end

if size(muOut, 1) ~= nOutIntervals
    muOut = repmat(muOut, [nOutIntervals 1]);
end

if size(alpha, 1) ~= nOutIntervals
    alpha = repmat(alpha, [nOutIntervals 1]);
end

%% Initialize measurement noise

noise = zeros(nEpochs,nSatTotal);

% Nominal measurement noise covariance
% R = sigma^2 * eye(nSatTotal);

% Satellite visibility and outlier masks
maskVisible = ~isnan(scenario.gnss.truePseudorange);
maskOutlier = false(nEpochs,nSatTotal);

%% Generate nominal noise (if enabled)

if flagNoise

    switch model

        case "gaussian"
            noise = sigma * randn(nEpochs,nSatTotal);
    end
end

%% Inject outliers (if enabled)

if flagOut

    for i = 1:nOutIntervals

        % Epochs affected by outliers
        epochsOut = idxEpochsOut(i,1):idxEpochsOut(i,2);

        % Outlier standard deviation
        sigmaOut = sqrt(alpha(i)) * sigma;

        for t = epochsOut

            % Visible satellites at current epoch
            idxVisible = find(maskVisible(t,:));
            nSatCurrent = numel(idxVisible);

            % Randomly select contaminated measurements
            nOut = round(nSatCurrent * eps(i));

            if nOut == 0
                continue;
            end

            idxOutlier = idxVisible(randperm(nSatCurrent,nOut));   % new random satellites each epoch

            % Generate outlier samples
            switch modelOut

                case "gaussian"

                    outliers = muOut(i) + sigmaOut * randn(1,nOut);

                case "laplacian"

                    u = rand(1,nOut) - 0.5;

                    outliers = muOut(i) - sigmaOut/sqrt(2) .* sign(u) .* log(1-2*abs(u));

                case {"student-t","student"}

                    assert(dof > 2, ...
                        'Student-t DOF must be greater than 2.');

                    outliers = muOut(i) + sigmaOut * sqrt((dof-2)/dof) * trnd(dof,1,nOut);

                otherwise

                    error('Unknown outlier model: %s',modelOut);

            end

            % Replace nominal noise with outliers
            noise(t,idxOutlier) = outliers;

            % Store outlier locations
            maskOutlier(t,idxOutlier) = true;

        end

    end

end

%% Generate noisy pseudorange measurements

% Mark unavailable measurements
noise(~maskVisible) = NaN;

% Add measurement noise 
pseudorange = pseudorange + noise;

%% Store ground-truth GNSS measurements and measurement errors

trial.gnss.pseudorange = pseudorange;
trial.gnss.trueMaskOutlier = maskOutlier;
trial.gnss.truePseudorangeError = noise;

   
end