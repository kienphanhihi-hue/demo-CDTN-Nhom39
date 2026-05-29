function p_los = los_probability_umi(distance_2d_m)
d = max(distance_2d_m, 10.0);
p_los = ones(size(d));
idx = d > 18.0;
p_los(idx) = 18.0 ./ d(idx) + exp(-d(idx) ./ 36.0) .* (1.0 - 18.0 ./ d(idx));
p_los = min(max(p_los, 0.0), 1.0);
end