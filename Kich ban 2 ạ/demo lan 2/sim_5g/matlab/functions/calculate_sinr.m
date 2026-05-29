function sinr_linear = calculate_sinr(tx_power_dbm, path_loss_db, noise_watt, interference_watt)
received_power_dbm = tx_power_dbm - path_loss_db;
signal_watt = dbm_to_watt(received_power_dbm);
sinr_linear = signal_watt ./ (noise_watt + interference_watt);
end