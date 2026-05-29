function [tx_power_dbm, fairness_history] = adaptive_power_control(initial_tx_power_dbm, path_loss_db, noise_watt, interference_watt, params, service_profile)
tx_power_dbm = initial_tx_power_dbm;
fairness_history = zeros(params.iterations, 1);
target_hit_count = 0;

if nargin < 6 || isempty(service_profile)
    service_weights = ones(size(tx_power_dbm));
    low_offsets = zeros(size(tx_power_dbm));
    high_offsets = zeros(size(tx_power_dbm));
else
    service_weights = service_profile.service_weight;
    low_offsets = service_profile.sinr_target_low_offset_db;
    high_offsets = service_profile.sinr_target_high_offset_db;
end

service_penalty_scale = max(0.5, 2.0 - service_weights);

for iter = 1:params.iterations
    sinr_linear = calculate_sinr(tx_power_dbm, path_loss_db, noise_watt, interference_watt);
    sinr_db = 10.0 .* log10(max(sinr_linear, 1e-12));
    throughput_bps = sinr_to_throughput(sinr_linear, params.bandwidth_hz);

    fairness_now = compute_jain_fairness(throughput_bps);
    fairness_history(iter) = fairness_now;

    if fairness_now >= params.fairness_target
        target_hit_count = target_hit_count + 1;
    else
        target_hit_count = 0;
    end

    if target_hit_count >= params.fairness_consecutive_target_iters
        fairness_history = fairness_history(1:iter);
        return;
    end

    user_low_target_db = params.sinr_target_low_db + low_offsets;
    user_high_target_db = params.sinr_target_high_db + high_offsets;
    low_mask = sinr_db < user_low_target_db;
    high_mask = sinr_db > user_high_target_db;
    emergency_mask = sinr_db < params.sinr_floor_db;

    low_thr = percentile_value(throughput_bps, params.fairness_low_percentile);
    high_thr = percentile_value(throughput_bps, params.fairness_high_percentile);
    low_thr_mask = throughput_bps <= low_thr;
    high_thr_mask = throughput_bps >= high_thr;

    median_sinr_db = median(sinr_db);
    relief_mask = sinr_db > (median_sinr_db + params.sinr_relief_margin_db);

    delta_power_db = zeros(size(tx_power_dbm));

    if any(low_mask)
        low_gap_db = user_low_target_db(low_mask) - sinr_db(low_mask);
        low_update_db = min(max(params.power_step_up_db + 0.25 .* low_gap_db, 0.0), params.max_power_delta_db);
        delta_power_db(low_mask) = delta_power_db(low_mask) + low_update_db;
    end

    if any(high_mask)
        high_gap_db = sinr_db(high_mask) - user_high_target_db(high_mask);
        high_update_db = min(max(params.power_step_down_db + 0.25 .* high_gap_db, 0.0), params.max_power_delta_db);
        delta_power_db(high_mask) = delta_power_db(high_mask) - high_update_db;
    end

    delta_power_db(low_thr_mask) = delta_power_db(low_thr_mask) + params.fairness_boost_step_db .* service_weights(low_thr_mask);
    delta_power_db(high_thr_mask) = delta_power_db(high_thr_mask) - params.fairness_penalty_step_db .* service_penalty_scale(high_thr_mask);
    delta_power_db(relief_mask) = delta_power_db(relief_mask) - 0.5 .* params.fairness_penalty_step_db;
    delta_power_db(emergency_mask) = delta_power_db(emergency_mask) + max(params.fairness_boost_step_db, params.power_step_up_db) .* service_weights(emergency_mask);

    delta_power_db = min(max(delta_power_db, -params.max_power_delta_db), params.max_power_delta_db);
    tx_power_dbm = tx_power_dbm + delta_power_db;

    tx_power_dbm = min(max(tx_power_dbm, params.min_tx_power_dbm), params.max_tx_power_dbm);

    if iter > 1
        fairness_gain = fairness_history(iter) - fairness_history(iter - 1);
        if fairness_history(iter) >= params.fairness_target && fairness_gain < params.fairness_min_improvement
            fairness_history = fairness_history(1:iter);
            return;
        end
    end
end

fairness_history = fairness_history(1:params.iterations);
end

function value = percentile_value(values, p)
sorted_values = sort(values(:));
n = numel(sorted_values);
if n == 0
    value = 0.0;
    return;
end

rank = max(1, min(n, round((p ./ 100.0) .* n)));
value = sorted_values(rank);
end