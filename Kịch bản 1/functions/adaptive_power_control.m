function tx_power_dbm = adaptive_power_control(initial_tx_power_dbm, path_loss_db, noise_watt, interference_watt, params)
tx_power_dbm = initial_tx_power_dbm;

for iter = 1:params.iterations
    sinr_linear = calculate_sinr(tx_power_dbm, path_loss_db, noise_watt, interference_watt);
    sinr_db = 10.0 .* log10(max(sinr_linear, 1e-12));

    low_mask = sinr_db < params.sinr_target_low_db;
    high_mask = sinr_db > params.sinr_target_high_db;

    if any(low_mask)
        low_gap_db = params.sinr_target_low_db - sinr_db(low_mask);
        low_update_db = min(max(params.power_step_up_db + 0.35 .* low_gap_db, 0.0), 4.0);
        tx_power_dbm(low_mask) = tx_power_dbm(low_mask) + low_update_db;
    end

    if any(high_mask)
        high_gap_db = sinr_db(high_mask) - params.sinr_target_high_db;
        high_update_db = min(max(params.power_step_down_db + 0.25 .* high_gap_db, 0.0), 3.0);
        tx_power_dbm(high_mask) = tx_power_dbm(high_mask) - high_update_db;
    end

    tx_power_dbm = min(max(tx_power_dbm, params.min_tx_power_dbm), params.max_tx_power_dbm);
end
end