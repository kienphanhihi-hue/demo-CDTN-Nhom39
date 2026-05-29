function plot_heatmap(users, gnb, metric)
    % --- KIỂM TRA VÀ CHỈNH SỬA DỮ LIỆU ĐỂ TRÁNH LỖI SCATTER ---
    % Đảm bảo metric là vector cột và có cùng số lượng với users
    metric = double(metric(:)); 
    if length(metric) > size(users, 1)
        metric = metric(1:size(users, 1));
    elseif length(metric) < size(users, 1)
        metric = [metric; zeros(size(users, 1) - length(metric), 1)];
    end

    % --- BẮT ĐẦU VẼ ---
    hold on; grid on;
    % Vẽ người dùng với màu sắc dựa trên metric (SINR)
    scatter(users(:,1), users(:,2), 45, metric, 'filled');
    
    % Vẽ các trạm phát sóng (gNB) bằng hình tam giác đỏ
    plot(gnb(:,1), gnb(:,2), '^r', 'MarkerSize', 12, 'LineWidth', 2, 'MarkerFaceColor', 'r');
    
    % Cấu hình hiển thị
    colormap('jet'); % Bảng màu từ xanh (thấp) đến đỏ (cao)
    cb = colorbar;
    ylabel(cb, 'SINR (dB)');
    xlabel('X Position (m)'); 
    ylabel('Y Position (m)');
    title('User SINR Heatmap');
    
    hold off;
end