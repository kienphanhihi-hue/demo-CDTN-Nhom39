function distance_m = calculate_distance(users, base_station)
distance_m = sqrt((users(:, 1) - base_station(1)).^2 + (users(:, 2) - base_station(2)).^2);
distance_m = max(distance_m, 1.0);
end