function scenarios = get_predefined_scenarios(base)
scenarios = repmat(struct('name', '', 'description', '', 'params', base), 10, 1);

scenarios(1).name = 'A_baseline_edge_users';
scenarios(1).description = 'Baseline context with edge-user weakness.';
scenarios(1).params = base;
scenarios(1).params.num_users = 70;

scenarios(2).name = 'B_peak_load';
scenarios(2).description = 'Higher user load near peak-hour behavior.';
scenarios(2).params = base;
scenarios(2).params.num_users = 100;

scenarios(3).name = 'C_high_interference';
scenarios(3).description = 'Higher interference floor and stronger neighboring activity.';
scenarios(3).params = base;
scenarios(3).params.constant_interference_dbm = -100.0;
scenarios(3).params.num_neighbor_cells = 6;

scenarios(4).name = 'D_urban_obstruction';
scenarios(4).description = 'More severe blockage represented by stronger NLOS shadowing.';
scenarios(4).params = base;
scenarios(4).params.shadowing_std_nlos_db = 9.0;

scenarios(5).name = 'E_suboptimal_initial_power';
scenarios(5).description = 'Conservative initial TX power before optimization.';
scenarios(5).params = base;
scenarios(5).params.initial_tx_power_dbm = 26.0;

scenarios(6).name = 'F_higher_service_quality_target';
scenarios(6).description = 'Higher service expectation with stricter SINR targets.';
scenarios(6).params = base;
scenarios(6).params.sinr_target_low_db = 12.0;
scenarios(6).params.sinr_target_high_db = 27.0;

scenarios(7).name = 'G_video_100_users';
scenarios(7).description = 'Homogeneous traffic: 100 users with video demand.';
scenarios(7).params = base;
scenarios(7).params.num_users = 100;
scenarios(7).params.traffic_profile = 'video_only';

scenarios(8).name = 'H_video_50_users';
scenarios(8).description = 'Homogeneous traffic: 50 users with video demand.';
scenarios(8).params = base;
scenarios(8).params.num_users = 50;
scenarios(8).params.traffic_profile = 'video_only';

scenarios(9).name = 'I_mixed_100_random';
scenarios(9).description = 'Mixed random traffic for 100 users (video/game/voice/data).';
scenarios(9).params = base;
scenarios(9).params.num_users = 100;
scenarios(9).params.traffic_profile = 'mixed_random';

scenarios(10).name = 'J_Custom_User_Profile';
scenarios(10).description = 'Runs the exact traffic profile and user count specified in default_params.m';
scenarios(10).params = base;

end