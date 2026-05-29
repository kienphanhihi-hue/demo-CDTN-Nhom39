function params = default_params()
params = struct();

params.cell_radius_m = 300.0;
params.num_users = 100;
params.frequency_hz = 3.5e9;
params.bandwidth_hz = 100e6;
params.noise_density_dbm_per_hz = -174.0;
params.noise_figure_db = 7.0;

params.initial_tx_power_dbm = 20.0;
params.min_tx_power_dbm = -20.0;
params.max_tx_power_dbm = 50.0;

params.sinr_target_low_db = 12.0;
params.sinr_target_high_db = 12.0;
params.power_step_up_db = 0.0;
params.power_step_down_db = 0.0;
params.iterations = 150;

params.fairness_target = 0.95;
params.fairness_min_improvement = 1e-6;
params.fairness_consecutive_target_iters = 5;
params.fairness_low_percentile = 50;
params.fairness_high_percentile = 50;
params.fairness_boost_step_db = 0.02;
params.fairness_penalty_step_db = 0.02;
params.max_power_delta_db = 3.0;
params.sinr_floor_db = 2.0;
params.sinr_relief_margin_db = 4.0;

params.enable_inter_cell_interference = true;
params.constant_interference_dbm = -110.0;
params.num_neighbor_cells = 3;
params.inter_site_distance_m = 600.0;
params.neighbor_tx_power_dbm = 33.0;

params.gnb_height_m = 10.0;
params.ue_height_m = 1.5;
params.shadowing_std_los_db = 4.0;
params.shadowing_std_nlos_db = 7.0;

% params set UE mặc định random hoặc khoảng cách bằng nhau: 'random', 'fixed_grid'
params.ue_distribution = 'fixed_grid';

params.random_seed = 42;
params.seed_list = 42:45;
params.enable_scenario_batch = true;

% params set traffic profile là 'mixed_random', 'video_only', 'game_only', 'voice_only', 'data_only'
params.traffic_profile = 'video_only';
params.service_mix_video_pct = 40;
params.service_mix_game_pct = 30;
params.service_mix_voice_pct = 20;
params.service_mix_data_pct = 10;

params.service_weight_video = 1.35;
params.service_weight_game = 1.15;
params.service_weight_voice = 1.00;
params.service_weight_data = 0.90;

params.service_sinr_offset_low_video_db = 2.0;
params.service_sinr_offset_low_game_db = 1.0;
params.service_sinr_offset_low_voice_db = 0.0;
params.service_sinr_offset_low_data_db = -0.5;

params.service_sinr_offset_high_video_db = 2.0;
params.service_sinr_offset_high_game_db = 1.0;
params.service_sinr_offset_high_voice_db = 0.0;
params.service_sinr_offset_high_data_db = -0.5;

% Keep one homogeneous scenario when batch mode is enabled.
params.scenario_select = 10;
end