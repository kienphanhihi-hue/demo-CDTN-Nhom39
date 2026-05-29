function total_interference_watt = calculate_interference_profile_watt(users, params)
if ~params.enable_inter_cell_interference || params.num_neighbor_cells <= 0
    total_interference_watt = zeros(size(users, 1), 1);
    return;
end

neighbor_cells = generate_neighbor_cells(params.inter_site_distance_m, params.num_neighbor_cells);
total_interference_watt = zeros(size(users, 1), 1);

for i = 1:size(neighbor_cells, 1)
    nb = neighbor_cells(i, :);
    d_nb = calculate_distance(users, nb);

    p_los_nb = los_probability_umi(d_nb);
    is_los_nb = rand(size(d_nb)) < p_los_nb;

    pl_nb = path_loss_3gpp_umi(d_nb, params.frequency_hz, is_los_nb, params.gnb_height_m, params.ue_height_m);

    sh_nb = zeros(size(d_nb));
    sh_nb(is_los_nb) = params.shadowing_std_los_db .* randn(sum(is_los_nb), 1);
    sh_nb(~is_los_nb) = params.shadowing_std_nlos_db .* randn(sum(~is_los_nb), 1);

    fading_power_linear = -log(max(rand(size(d_nb)), 1e-12));
    fading_power_linear = min(max(fading_power_linear, 1e-3), 10.0);
    fading_db = 10.0 .* log10(fading_power_linear);

    rx_interf_dbm = params.neighbor_tx_power_dbm - (pl_nb + sh_nb) + fading_db;
    total_interference_watt = total_interference_watt + dbm_to_watt(rx_interf_dbm);
end
end