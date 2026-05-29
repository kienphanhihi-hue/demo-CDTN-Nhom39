function save_single_run_outputs(sim, output_dir)
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

sinr_all = [sim.sinr_before_db; sim.sinr_after_db];
sinr_vmin = min(sinr_all);
sinr_vmax = max(sinr_all);

% Dòng 10: Vẽ Heatmap TRƯỚC tối ưu
figure('Visible', 'off'); % Vẽ ẩn để lưu file
gnb_pos = [0,0; 250,0; -250,0; 125,216.5; 125,-216.5; -125,216.5; -125,-216.5];
plot_heatmap(sim.users, gnb_pos, sim.sinr_before_db);
saveas(gcf, fullfile(output_dir, 'sinr_heatmap_before.png'));

% Dòng tiếp theo: Vẽ Heatmap SAU tối ưu
figure('Visible', 'off');
plot_heatmap(sim.users, gnb_pos, sim.sinr_after_db);
saveas(gcf, fullfile(output_dir, 'sinr_heatmap_after.png'));
plot_cdf(sim.throughput_before_mbps, sim.throughput_after_mbps, fullfile(output_dir, 'throughput_cdf_comparison.png'));
plot_bar_comparison(sim.summary.total_throughput_before_mbps, sim.summary.total_throughput_after_mbps, fullfile(output_dir, 'total_throughput_bar.png'));
plot_sinr_histogram(sim.sinr_before_db, sim.sinr_after_db, fullfile(output_dir, 'sinr_histogram.png'));
plot_sinr_gain_heatmap(sim.users, sim.sinr_after_db - sim.sinr_before_db, fullfile(output_dir, 'sinr_gain_heatmap.png'));

writetable(sim.results_table, fullfile(output_dir, 'simulation_results.csv'));
summary_table = struct2table(sim.summary);
writetable(summary_table, fullfile(output_dir, 'summary_metrics.csv'));
end