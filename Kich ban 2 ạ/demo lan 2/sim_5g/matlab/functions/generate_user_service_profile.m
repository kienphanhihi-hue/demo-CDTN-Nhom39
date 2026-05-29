function service_profile = generate_user_service_profile(params)
num_users = params.num_users;

labels = {'video', 'game', 'voice', 'data'};
weights = [params.service_weight_video, params.service_weight_game, params.service_weight_voice, params.service_weight_data];
low_offsets = [params.service_sinr_offset_low_video_db, params.service_sinr_offset_low_game_db, ...
    params.service_sinr_offset_low_voice_db, params.service_sinr_offset_low_data_db];
high_offsets = [params.service_sinr_offset_high_video_db, params.service_sinr_offset_high_game_db, ...
    params.service_sinr_offset_high_voice_db, params.service_sinr_offset_high_data_db];

if ~isfield(params, 'traffic_profile') || isempty(params.traffic_profile)
    traffic_profile = 'mixed_random';
else
    traffic_profile = lower(string(params.traffic_profile));
end

switch char(traffic_profile)
    case 'video_only'
        service_id = ones(num_users, 1);
    case 'game_only'
        service_id = 2 * ones(num_users, 1);
    case 'voice_only'
        service_id = 3 * ones(num_users, 1);
    case 'data_only'
        service_id = 4 * ones(num_users, 1);
    case 'mixed_random'
        percentages = [params.service_mix_video_pct, params.service_mix_game_pct, ...
            params.service_mix_voice_pct, params.service_mix_data_pct];
        service_id = sample_services(num_users, percentages);
    otherwise
        % Fallback keeps compatibility with earlier versions.
        service_id = sample_services(num_users, [40, 30, 20, 10]);
        traffic_profile = "mixed_random";
end

service_names = labels(service_id).';
service_weights = weights(service_id).';
sinr_low_offsets = low_offsets(service_id).';
sinr_high_offsets = high_offsets(service_id).';

service_profile = struct();
service_profile.traffic_profile = char(traffic_profile);
service_profile.service_id = service_id;
service_profile.service_name = service_names;
service_profile.service_weight = service_weights;
service_profile.sinr_target_low_offset_db = sinr_low_offsets;
service_profile.sinr_target_high_offset_db = sinr_high_offsets;
end

function service_id = sample_services(num_users, percentages)
prob = max(percentages(:), 0.0);
prob_sum = sum(prob);
if prob_sum <= 0
    prob = [0.4; 0.3; 0.2; 0.1];
else
    prob = prob ./ prob_sum;
end

cdf_values = cumsum(prob);
r = rand(num_users, 1);
service_id = ones(num_users, 1);
for i = 1:num_users
    service_id(i) = find(r(i) <= cdf_values, 1, 'first');
end
end
