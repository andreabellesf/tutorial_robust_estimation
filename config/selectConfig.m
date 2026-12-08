function cfg = selectConfig(scenarioName)

switch scenarioName
    case 'real_dlr_site',     cfg = real_data_scenario_1_config();                 % real_data_scenario_1_config.m
    case 'real_highway',      cfg = real_data_scenario_2_config();                 % real_data_scenario_2_config.m
    case 'simulated_nominal', cfg = synth_data_nominal_scenario_config();          % synth_data_nominal_scenario_config.m
    case 'simulated_test1',   cfg = synth_data_outliers_test_1_scenario_config();  % synth_data_outliers_test_1_scenario_config.m
    case 'simulated_test2',   cfg = synth_data_outliers_test_2_scenario_config();  % synth_data_outliers_test_2_scenario_config.m
    case 'simulated_test3',   cfg = synth_data_outliers_test_3_scenario_config();  % synth_data_outliers_test_3_scenario_config.m
    otherwise
        error(['Unknown scenario ''%s''. Valid names: real_dlr_site, real_highway, ' ...
               'simulated_nominal, simulated_test1, simulated_test2, simulated_test3.'], scenarioName);
end

end
