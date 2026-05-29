function neighbor_cells = generate_neighbor_cells(inter_site_distance_m, num_neighbor_cells)
angles = linspace(0.0, 2.0 * pi, num_neighbor_cells + 1);
angles(end) = [];
neighbor_cells = [inter_site_distance_m .* cos(angles(:)), inter_site_distance_m .* sin(angles(:))];
end