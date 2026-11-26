function trial = generateNoise(scenario, dt, nEpochs, sigma, outliers, noise_flag)
%==========================================================================
% FUNCTION: generateNoise
%--------------------------------------------------------------------------
% PURPOSE:
%   Generates noise according to a contaminated model:
%
%       n_i ~ (1 - ε) * N(0, σ²) + ε * RES_outlier(μ, κ(σ)²)
%
%   where the outlier component RES_outlier can be Gaussian, Laplacian,
%   or Student-t, according to config.noise.model.
%
% INPUT (from config):
%   scenario
%   nEpochs
%   sigma           : pseudorange std
%   outliers        : outliers profile
%
% OUTPUT:
%   noise           : generated noise vector [N_obs x 1]
%   SigmaTrue       : covariance matrix (with increased variance for outliers)
%   indicesOutlier  : indices of outlier samples
%
%==========================================================================

    %% Start from reference scenario
    trial.time = scenario.time;
    trial.gnss = scenario.gnss;
    nSatTotal = size(scenario.gnss.truePseudorange, 2); % maximum number of observations
    model = outliers.type; % distribution model of outliers
    nOutIntervals = size(outliers.times, 1);
    idxEpochsOut = outliers.times;
    eps = outliers.epsilon;
    muOut = outliers.mu;
    alpha = outliers.alpha;

    if size(eps, 1) ~= nOutIntervals
        eps = repmat(eps, [nOutIntervals 1]);
    end

    if size(muOut, 1) ~= nOutIntervals
        muOut = repmat(muOut, [nOutIntervals 1]);
    end

    if size(alpha, 1) ~= nOutIntervals
        alpha = repmat(alpha, [nOutIntervals 1]);
    end

    %% Base Gaussian noise (nominal, mean 0)
   
    R = sigma^2 * eye(nSatTotal);
    
    noise = mgd( nEpochs, nSatTotal, zeros(1,nSatTotal), R );

    if outliers.enabled

        %% Generate outlier noise samples
        for i = 1:nOutIntervals

            %%% Obtain number of visible satellites at each epoch
            nSatCurrent = numel(find(~isnan(scenario.gnss.truePseudorange(i,:))));

            %%% Randomly select which samples are outliers
            nOut = round(nSatCurrent * eps(i));
            indicesOutlier = randperm(nSatCurrent, nOut);

            epochsOut = idxEpochsOut(i, 1):dt:idxEpochsOut(i, 2);
            nEpochsOut = numel(epochsOut);

            switch model
                case "gaussian"
                    outliers = muOut(i) + sqrt(alpha(i)) .* sigma .* randn(nOut, nEpochsOut);

                case "laplacian"
                    u = rand(nOut, nEpochsOut) - 0.5;
                    outliers = muOut(i) - sign(u) .* sqrt(alpha(i)/2) * sigma .* log(1 - 2*abs(u));

                case {"student-t", "student"}
                    dof = 2*sigma^2*alpha(i)/(sigma^2*alpha(i)-1);
                    if dof<=2
                        warning("Corresponding DOF value in the t distribution is lower than 2");
                    end
                    outliers = muOut(i) + trnd(dof, nOut, nEpochsOut);

                otherwise
                    error('Unknown outlier model: %s', model);
            end

            %%% Replace nominal samples by outliers

            noise(epochsOut, indicesOutlier) = outliers.';

            trial.gnss.trueIndicesOutlier{i} = indicesOutlier;

        end

    end

    if noise_flag
        trial.gnss.pseudorange = scenario.gnss.truePseudorange + noise;
    else
        trial.gnss.pseudorange = scenario.gnss.truePseudorange;
    end

    %% Store true measurement errors
    trial.gnss.truePseudorangeError = noise;
   
end