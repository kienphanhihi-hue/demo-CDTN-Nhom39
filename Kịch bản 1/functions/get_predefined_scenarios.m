function scenarios = get_predefined_scenarios(base)
scenarios = repmat(struct('name', '', 'description', '', 'params', base), 6, 1);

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
end