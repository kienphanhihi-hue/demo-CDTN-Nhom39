function plot_sinr_gain_heatmap(users, sinr_gain_db, output_path)
fig = figure('Visible', 'off');
limit = max(abs(sinr_gain_db));
if limit < 1e-6
    limit = 1e-6;
end
scatter(users(:,1), users(:,2), 45, sinr_gain_db, 'filled');
colormap('jet');
cb = colorbar;
cb.Label.String = 'SINR Gain (dB)';
caxis([-limit, limit]);
xlabel('X Position (m)');
ylabel('Y Position (m)');
title('User SINR Gain Heatmap (After - Before)');
axis equal;
grid on;
set(gca, 'GridAlpha', 0.25);
exportgraphics(fig, output_path, 'Resolution', 200);
close(fig);
end