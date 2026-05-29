function sim = run_simulation(params)
if isfield(params, 'random_seed') && ~isempty(params.random_seed)
    used_seed = params.random_seed;
else
    used_seed = randi(2^31 - 1);
    params.random_seed = used_seed;
end
rng(used_seed);

if isfield(params, 'ue_distribution') && ~isempty(params.ue_distribution)
    distribution = params.ue_distribution;
else
    distribution = 'random';
end

base_station = [0.0, 0.0];
users = generate_users(params.num_users, params.cell_radius_m, distribution);
service_profile = generate_user_service_profile(params);
distance_2d_m = calculate_distance(users, base_station);

los_prob = los_probability_umi(distance_2d_m);
is_los = rand(params.num_users, 1) < los_prob;

path_loss_serving_db = path_loss_3gpp_umi(distance_2d_m, params.frequency_hz, is_los, params.gnb_height_m, params.ue_height_m);
shadowing_db = zeros(params.num_users, 1);
los_idx = is_los;
nlos_idx = ~is_los;
shadowing_db(los_idx) = params.shadowing_std_los_db .* randn(sum(los_idx), 1);
shadowing_db(nlos_idx) = params.shadowing_std_nlos_db .* randn(sum(nlos_idx), 1);
path_loss_total_db = path_loss_serving_db + shadowing_db;

noise_watt = calculate_noise_power_watt(params.noise_density_dbm_per_hz, params.bandwidth_hz, params.noise_figure_db);
spatial_interf_watt = calculate_interference_profile_watt(users, params);
const_interf_watt = dbm_to_watt(params.constant_interference_dbm);
interference_watt = const_interf_watt + spatial_interf_watt;

tx_before_dbm = params.initial_tx_power_dbm .* ones(params.num_users, 1);
sinr_before_linear = calculate_sinr(tx_before_dbm, path_loss_total_db, noise_watt, interference_watt);
sinr_before_db = 10 .* log10(max(sinr_before_linear, 1e-12));
throughput_before_bps = sinr_to_throughput(sinr_before_linear, params.bandwidth_hz);

[tx_after_dbm, fairness_history] = adaptive_power_control(tx_before_dbm, path_loss_total_db, noise_watt, interference_watt, params, service_profile);
sinr_after_linear = calculate_sinr(tx_after_dbm, path_loss_total_db, noise_watt, interference_watt);
sinr_after_db = 10 .* log10(max(sinr_after_linear, 1e-12));
throughput_after_bps = sinr_to_throughput(sinr_after_linear, params.bandwidth_hz);

throughput_before_mbps = throughput_before_bps ./ 1e6;
throughput_after_mbps = throughput_after_bps ./ 1e6;

summary = struct();
summary.min_throughput_before_mbps = min(throughput_before_mbps);
summary.min_throughput_after_mbps = min(throughput_after_mbps);
summary.total_throughput_before_mbps = sum(throughput_before_mbps);
summary.total_throughput_after_mbps = sum(throughput_after_mbps);
summary.jain_fairness_before = compute_jain_fairness(throughput_before_bps);
summary.jain_fairness_after = compute_jain_fairness(throughput_after_bps);
summary.used_seed = used_seed;
summary.fairness_target = params.fairness_target;
summary.fairness_improved = summary.jain_fairness_after > summary.jain_fairness_before;
summary.fairness_target_met = summary.jain_fairness_after >= params.fairness_target;
summary.fairness_pass = summary.fairness_improved && summary.fairness_target_met;
summary.fairness_history_min = min(fairness_history);
summary.fairness_history_max = max(fairness_history);
summary.traffic_profile = service_profile.traffic_profile;
summary.video_user_count = sum(strcmp(service_profile.service_name, 'video'));
summary.game_user_count = sum(strcmp(service_profile.service_name, 'game'));
summary.voice_user_count = sum(strcmp(service_profile.service_name, 'voice'));
summary.data_user_count = sum(strcmp(service_profile.service_name, 'data'));
summary.min_throughput_improvement_percent = 100 .* (summary.min_throughput_after_mbps - summary.min_throughput_before_mbps) ./ max(summary.min_throughput_before_mbps, 1e-12);
summary.total_throughput_improvement_percent = 100 .* (summary.total_throughput_after_mbps - summary.total_throughput_before_mbps) ./ max(summary.total_throughput_before_mbps, 1e-12);

results_table = table((1:params.num_users).', users(:, 1), users(:, 2), distance_2d_m, double(is_los), ...
    string(service_profile.service_name), service_profile.service_weight, shadowing_db, path_loss_total_db, interference_watt, tx_before_dbm, tx_after_dbm, ...
    sinr_before_db, sinr_after_db, (sinr_after_db - sinr_before_db), throughput_before_mbps, throughput_after_mbps, ...
    'VariableNames', {'user_id','x_m','y_m','distance_m','is_los','service_type','service_weight','shadowing_db','path_loss_db','interference_watt', ...
    'tx_power_before_dbm','tx_power_after_dbm','sinr_before_db','sinr_after_db','sinr_gain_db','throughput_before_mbps','throughput_after_mbps'});

sim = struct();
sim.params = params;
sim.users = users;
sim.sinr_before_db = sinr_before_db;
sim.sinr_after_db = sinr_after_db;
sim.throughput_before_mbps = throughput_before_mbps;
sim.throughput_after_mbps = throughput_after_mbps;
sim.results_table = results_table;
sim.summary = summary;
sim.fairness_history = fairness_history;
sim.service_profile = service_profile;
end