function plot_cdf(before_mbps, after_mbps, output_path)
fig = figure('Visible', 'off');

before_sorted = sort(before_mbps(:));
after_sorted = sort(after_mbps(:));

cdf_before = (1:numel(before_sorted)) ./ numel(before_sorted);
cdf_after = (1:numel(after_sorted)) ./ numel(after_sorted);

plot(before_sorted, cdf_before, 'LineWidth', 2); hold on;
plot(after_sorted, cdf_after, 'LineWidth', 2);
xlabel('Throughput (Mbps)');
ylabel('CDF');
title('Throughput CDF Comparison');
legend('Before', 'After', 'Location', 'southeast');
grid on;
set(gca, 'GridAlpha', 0.25);
exportgraphics(fig, output_path, 'Resolution', 200);
%close(fig);
end