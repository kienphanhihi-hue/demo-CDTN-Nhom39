function noise_watt = calculate_noise_power_watt(noise_density_dbm_per_hz, bandwidth_hz, noise_figure_db)
noise_power_dbm = noise_density_dbm_per_hz + 10.0 .* log10(bandwidth_hz) + noise_figure_db;
noise_watt = dbm_to_watt(noise_power_dbm);
end