function plot_bar_comparison(total_before_mbps, total_after_mbps, output_path)
fig = figure('Visible', 'off');
vals = [total_before_mbps, total_after_mbps];
b = bar(vals);
b.FaceColor = 'flat';
b.CData = [0.30 0.47 0.65; 0.96 0.53 0.13];
set(gca, 'XTickLabel', {'Before','After'});
ylabel('Total Throughput (Mbps)');
title('Total Throughput Before vs After');
grid on;
set(gca, 'GridAlpha', 0.25);
exportgraphics(fig, output_path, 'Resolution', 200);
%close(fig);
end