function plot_sinr_histogram(sinr_before_db, sinr_after_db, output_path)
fig = figure('Visible', 'off');
histogram(sinr_before_db, 20, 'FaceAlpha', 0.6); hold on;
histogram(sinr_after_db, 20, 'FaceAlpha', 0.6);
xlabel('SINR (dB)');
ylabel('Number of Users');
title('SINR Distribution');
legend('Before', 'After', 'Location', 'best');
grid on;
set(gca, 'GridAlpha', 0.25);
exportgraphics(fig, output_path, 'Resolution', 200);
close(fig);
end