function params = default_params()
params = struct();

params.cell_radius_m = 300.0;
params.num_users = 100;
params.frequency_hz = 3.5e9;
params.bandwidth_hz = 100e6;
params.noise_density_dbm_per_hz = -174.0;
params.noise_figure_db = 7.0;

params.initial_tx_power_dbm = 30.0;
params.min_tx_power_dbm = 10.0;
params.max_tx_power_dbm = 40.0;

params.sinr_target_low_db = 10.0;
params.sinr_target_high_db = 25.0;
params.power_step_up_db = 1.5;
params.power_step_down_db = 0.5;
params.iterations = 8;

params.enable_inter_cell_interference = true;
params.constant_interference_dbm = -110.0;
params.num_neighbor_cells = 3;
params.inter_site_distance_m = 600.0;
params.neighbor_tx_power_dbm = 33.0;

params.gnb_height_m = 10.0;
params.ue_height_m = 1.5;
params.shadowing_std_los_db = 4.0;
params.shadowing_std_nlos_db = 7.0;

params.random_seed = 42;
end