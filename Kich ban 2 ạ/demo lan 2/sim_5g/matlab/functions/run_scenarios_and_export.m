function scenario_table = run_scenarios_and_export(base_params, outputs_dir)
all_scenarios = get_predefined_scenarios(base_params);
scenarios = select_scenarios(all_scenarios, base_params);
scenarios_root = fullfile(outputs_dir, 'scenarios');
if ~exist(scenarios_root, 'dir')
    mkdir(scenarios_root);
end

rows = cell(numel(scenarios), 25);

for i = 1:numel(scenarios)
    sc = scenarios(i);
    if sc.params.num_users < 50 || sc.params.num_users > 100
        error('Scenario %s has num_users outside [50, 100].', sc.name);
    end

    if isfield(sc.params, 'seed_list') && ~isempty(sc.params.seed_list)
        seed_list = sc.params.seed_list;
    else
        seed_list = sc.params.random_seed;
    end

    num_seeds = numel(seed_list);
    fairness_before = zeros(num_seeds, 1);
    fairness_after = zeros(num_seeds, 1);
    fairness_gain = zeros(num_seeds, 1);
    fairness_pass = false(num_seeds, 1);
    min_tp_before = zeros(num_seeds, 1);
    min_tp_after = zeros(num_seeds, 1);
    total_tp_before = zeros(num_seeds, 1);
    total_tp_after = zeros(num_seeds, 1);

    sc_dir = fullfile(scenarios_root, sc.name);
    if ~exist(sc_dir, 'dir')
        mkdir(sc_dir);
    end

    seed_rows = cell(num_seeds, 7);
    for j = 1:num_seeds
        sc.params.random_seed = seed_list(j);
        sim_sc = run_simulation(sc.params);

        fairness_before(j) = sim_sc.summary.jain_fairness_before;
        fairness_after(j) = sim_sc.summary.jain_fairness_after;
        fairness_gain(j) = fairness_after(j) - fairness_before(j);
        fairness_pass(j) = sim_sc.summary.fairness_pass;
        min_tp_before(j) = sim_sc.summary.min_throughput_before_mbps;
        min_tp_after(j) = sim_sc.summary.min_throughput_after_mbps;
        total_tp_before(j) = sim_sc.summary.total_throughput_before_mbps;
        total_tp_after(j) = sim_sc.summary.total_throughput_after_mbps;

        seed_dir = fullfile(sc_dir, sprintf('seed_%d', seed_list(j)));
        save_single_run_outputs(sim_sc, seed_dir);

        seed_rows{j, 1} = seed_list(j);
        seed_rows{j, 2} = fairness_before(j);
        seed_rows{j, 3} = fairness_after(j);
        seed_rows{j, 4} = fairness_gain(j);
        seed_rows{j, 5} = fairness_pass(j);
        seed_rows{j, 6} = min_tp_after(j);
        seed_rows{j, 7} = total_tp_after(j);
    end

    seed_table = cell2table(seed_rows, 'VariableNames', {
        'seed','jain_fairness_before','jain_fairness_after','fairness_gain','fairness_pass','min_throughput_after_mbps','total_throughput_after_mbps'});
    writetable(seed_table, fullfile(sc_dir, 'seed_summary.csv'));

    mean_fairness_before = mean(fairness_before);
    mean_fairness_after = mean(fairness_after);
    mean_fairness_gain = mean(fairness_gain);
    pass_rate_percent = 100.0 .* mean(double(fairness_pass));
    all_seeds_pass = all(fairness_pass);
    worst_seed_fairness_after = min(fairness_after);
    best_seed_fairness_after = max(fairness_after);
    failed_seed_count = sum(~fairness_pass);

    rows{i, 1} = sc.name;
    rows{i, 2} = sc.description;
    rows{i, 3} = sc.params.num_users;
    rows{i, 4} = sc.params.sinr_target_low_db;
    rows{i, 5} = sc.params.sinr_target_high_db;
    rows{i, 6} = sc.params.initial_tx_power_dbm;
    rows{i, 7} = sc.params.constant_interference_dbm;
    rows{i, 8} = sc.params.shadowing_std_los_db;
    rows{i, 9} = sc.params.shadowing_std_nlos_db;
    rows{i,10} = sc.params.traffic_profile;
    rows{i,11} = mean(min_tp_before);
    rows{i,12} = mean(min_tp_after);
    rows{i,13} = mean(total_tp_before);
    rows{i,14} = mean(total_tp_after);
    rows{i,15} = mean_fairness_before;
    rows{i,16} = mean_fairness_after;
    rows{i,17} = 100.0 .* (rows{i,12} - rows{i,11}) ./ max(rows{i,11}, 1e-12);
    rows{i,18} = 100.0 .* (rows{i,14} - rows{i,13}) ./ max(rows{i,13}, 1e-12);
    rows{i,19} = mean_fairness_gain;
    rows{i,20} = worst_seed_fairness_after;
    rows{i,21} = best_seed_fairness_after;
    rows{i,22} = pass_rate_percent;
    rows{i,23} = all_seeds_pass;
    rows{i,24} = failed_seed_count;
    rows{i,25} = num_seeds;
end

scenario_table = cell2table(rows, 'VariableNames', {
    'scenario','description','num_users','sinr_target_low_db','sinr_target_high_db', ...
    'initial_tx_power_dbm','constant_interference_dbm','shadowing_std_los_db','shadowing_std_nlos_db', ...
    'traffic_profile', ...
    'min_throughput_before_mbps','min_throughput_after_mbps','total_throughput_before_mbps','total_throughput_after_mbps', ...
    'jain_fairness_before','jain_fairness_after','min_throughput_improvement_percent','total_throughput_improvement_percent', ...
    'fairness_gain','worst_seed_fairness_after','best_seed_fairness_after','fairness_pass_rate_percent', ...
    'all_seeds_pass','failed_seed_count','num_seeds'});

writetable(scenario_table, fullfile(outputs_dir, 'scenario_summary.csv'));
end

function selected = select_scenarios(all_scenarios, params)
selected = all_scenarios;
if ~isfield(params, 'scenario_select') || isempty(params.scenario_select)
    return;
end

selection = params.scenario_select;
if isnumeric(selection)
    idx = unique(round(selection(:)'));
    idx = idx(idx >= 1 & idx <= numel(all_scenarios));
    if isempty(idx)
        error('scenario_select does not contain valid scenario indices.');
    end
    selected = all_scenarios(idx);
    return;
end

if isstring(selection)
    selection = cellstr(selection);
end

if ischar(selection)
    selection = {selection};
end

if iscell(selection)
    names = {all_scenarios.name};
    mask = false(1, numel(all_scenarios));
    for k = 1:numel(selection)
        match = strcmpi(strtrim(selection{k}), names);
        mask = mask | match;
    end
    if ~any(mask)
        error('scenario_select names do not match any available scenarios.');
    end
    selected = all_scenarios(mask);
    return;
end

error('scenario_select must be numeric indices or scenario names.');
end