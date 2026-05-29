function scenario_table = run_scenarios_and_export(base_params, outputs_dir)
scenarios = get_predefined_scenarios(base_params);
scenarios_root = fullfile(outputs_dir, 'scenarios');
if ~exist(scenarios_root, 'dir')
    mkdir(scenarios_root);
end

rows = cell(numel(scenarios), 18);

for i = 1:numel(scenarios)
    sc = scenarios(i);
    if sc.params.num_users < 50 || sc.params.num_users > 100
        error('Scenario %s has num_users outside [50, 100].', sc.name);
    end

    sim_sc = run_simulation(sc.params);
    sc_dir = fullfile(scenarios_root, sc.name);
    save_single_run_outputs(sim_sc, sc_dir);

    rows{i, 1} = sc.name;
    rows{i, 2} = sc.description;
    rows{i, 3} = sc.params.num_users;
    rows{i, 4} = sc.params.sinr_target_low_db;
    rows{i, 5} = sc.params.sinr_target_high_db;
    rows{i, 6} = sc.params.initial_tx_power_dbm;
    rows{i, 7} = sc.params.constant_interference_dbm;
    rows{i, 8} = sc.params.shadowing_std_los_db;
    rows{i, 9} = sc.params.shadowing_std_nlos_db;
    rows{i,10} = sim_sc.summary.min_throughput_before_mbps;
    rows{i,11} = sim_sc.summary.min_throughput_after_mbps;
    rows{i,12} = sim_sc.summary.total_throughput_before_mbps;
    rows{i,13} = sim_sc.summary.total_throughput_after_mbps;
    rows{i,14} = sim_sc.summary.jain_fairness_before;
    rows{i,15} = sim_sc.summary.jain_fairness_after;
    rows{i,16} = sim_sc.summary.min_throughput_improvement_percent;
    rows{i,17} = sim_sc.summary.total_throughput_improvement_percent;
    rows{i,18} = sim_sc.summary.jain_fairness_after - sim_sc.summary.jain_fairness_before;
end

scenario_table = cell2table(rows, 'VariableNames', {
    'scenario','description','num_users','sinr_target_low_db','sinr_target_high_db', ...
    'initial_tx_power_dbm','constant_interference_dbm','shadowing_std_los_db','shadowing_std_nlos_db', ...
    'min_throughput_before_mbps','min_throughput_after_mbps','total_throughput_before_mbps','total_throughput_after_mbps', ...
    'jain_fairness_before','jain_fairness_after','min_throughput_improvement_percent','total_throughput_improvement_percent', ...
    'fairness_gain'});

writetable(scenario_table, fullfile(outputs_dir, 'scenario_summary.csv'));
end