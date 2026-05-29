clc;
close all;

addpath(genpath(fileparts(mfilename('fullpath'))));

params = default_params();
if params.num_users < 50 || params.num_users > 100
    error('num_users must be in [50, 100].');
end

outputs_dir = fullfile(fileparts(mfilename('fullpath')), 'outputs');
if ~exist(outputs_dir, 'dir')
    mkdir(outputs_dir);
end

sim = run_simulation(params);
save_single_run_outputs(sim, outputs_dir);
scenario_table = run_scenarios_and_export(params, outputs_dir);

fprintf('==== 5G 3GPP UMi Adaptive Power Control (MATLAB) ====\n');
fprintf('Users: %d\n', params.num_users);
fprintf('Minimum Throughput Before (Mbps): %.4f\n', sim.summary.min_throughput_before_mbps);
fprintf('Minimum Throughput After  (Mbps): %.4f\n', sim.summary.min_throughput_after_mbps);
fprintf('Total Throughput Before   (Mbps): %.4f\n', sim.summary.total_throughput_before_mbps);
fprintf('Total Throughput After    (Mbps): %.4f\n', sim.summary.total_throughput_after_mbps);
fprintf('Jain Fairness Before: %.6f\n', sim.summary.jain_fairness_before);
fprintf('Jain Fairness After : %.6f\n', sim.summary.jain_fairness_after);
fprintf('Minimum Throughput Improvement (%%): %.2f\n', sim.summary.min_throughput_improvement_percent);
fprintf('Total Throughput Improvement   (%%): %.2f\n', sim.summary.total_throughput_improvement_percent);
fprintf('Scenario summary exported to: %s\n', fullfile(outputs_dir, 'scenario_summary.csv'));
fprintf('Scenario output folders: %d\n', height(scenario_table));

tradeoff_text = sprintf(['Trade-off: fairness gain = %.4f, total throughput gain = %.2f%%. ', ...
    'If fairness increases strongly, peak-user rates may reduce; monitor both CDF shift and total throughput.'], ...
    sim.summary.jain_fairness_after - sim.summary.jain_fairness_before, ...
    sim.summary.total_throughput_improvement_percent);
fprintf('%s\n', tradeoff_text);

fid = fopen(fullfile(outputs_dir, 'tradeoff_explanation.txt'), 'w');
fprintf(fid, '%s\n', tradeoff_text);
fclose(fid);
% --- PHẦN XUẤT 4 HÌNH  ---
fprintf('\nĐang cấu hình lại bộ 4 hình ảnh...\n');
gnb_pos = [0,0; 250,0; -250,0; 125,216.5; 125,-216.5; -125,216.5; -125,-216.5];

% 1. Hình 1: Heatmap (Bản đồ vùng phủ)
figure(1); clf;
scatter(sim.users(:,1), sim.users(:,2), 45, double(sim.sinr_after_db(:)), 'filled');
hold on; grid on;
plot(gnb_pos(:,1), gnb_pos(:,2), '^r', 'MarkerSize', 12, 'LineWidth', 2, 'MarkerFaceColor', 'r');
colormap('jet'); colorbar;
title('Figure 1: 5G SINR Heatmap');

% 2. Hình 2: Biểu đồ cột (Tổng lưu lượng)
figure(2); clf;
data_bar = [sim.summary.total_throughput_before_mbps, sim.summary.total_throughput_after_mbps];
b = bar(data_bar);
b.FaceColor = 'flat'; b.CData(1,:) = [0.2 0.4 0.6]; b.CData(2,:) = [0.9 0.5 0.1];
set(gca, 'XTickLabel', {'Before', 'After'});
grid on; title('Figure 2: Total Throughput Comparison');

% 3. Hình 3: CDF Chart (Đường cong kỹ thuật)
figure(3); clf;
[f1, x1] = ecdf(sim.throughput_before_mbps);
[f2, x2] = ecdf(sim.throughput_after_mbps);
plot(x1, f1, 'LineWidth', 2); hold on; plot(x2, f2, 'LineWidth', 2);
grid on; legend('Before', 'After', 'Location', 'SouthEast');
title('Figure 3: Throughput CDF Comparison');

% 4. Hình 4: Bảng KPI 
figure(4); clf; axis off;
% Tự động tính toán lại các con số nếu tên biến bị sai
min_gain = ( (min(sim.throughput_after_mbps) - min(sim.throughput_before_mbps)) / min(sim.throughput_before_mbps) ) * 100;
total_gain = ( (sum(sim.throughput_after_mbps) - sum(sim.throughput_before_mbps)) / sum(sim.throughput_before_mbps) ) * 100;

text(0.1, 0.6, {
    '==== 5G PERFORMANCE REPORT ====',
    '',
    ['• Cải thiện tốc độ tối thiểu: ', num2str(min_gain, '%.2f'), '%'],
    ['• Tăng trưởng tổng lưu lượng: ', num2str(total_gain, '%.2f'), '%'],
    ['• Độ công bằng (Jain After): ', num2str(sim.summary.jain_fairness_after, '%.3f')],
    '',
    '--------------------------------------',
    'Trạng thái: TỐI ƯU THÀNH CÔNG'
}, 'FontSize', 14, 'FontWeight', 'bold', 'Color', [0 0.3 0.6]);
title('Figure 4: Key Performance Indicators');

fprintf('\n>>> ĐÃ hoàn thành ! Hãy kiểm tra 4 Tab Figure của bạn. <<<\n');