# Mô phỏng tối ưu hiệu năng mạng 5G bằng điều khiển công suất phát thích nghi

Tài liệu này mô tả đầy đủ dự án Python mô phỏng một trạm gốc 5G (gNB) phục vụ nhiều thiết bị người dùng (UE), tính SINR và throughput, sau đó tối ưu bằng thuật toán điều chỉnh công suất phát theo ngưỡng SINR.

## 1. Tổng quan dự án

Mục tiêu của mô phỏng:

- Mô phỏng một cell 5G bán kính 300 m.
- Phân bố ngẫu nhiên 50-100 UE trong mặt phẳng 2D (mặc định 100 UE).
- Tính SINR cho từng UE.
- Chuyển SINR thành throughput theo công thức Shannon.
- Áp dụng adaptive power control để cải thiện nhóm UE yếu.
- So sánh trước và sau tối ưu theo các KPI kỹ thuật và KPI người dùng.
- Xuất biểu đồ và CSV phục vụ báo cáo.

Các tệp chính trong dự án:

- [sim_5g_power_control.py](sim_5g_power_control.py): mã nguồn mô phỏng.
- [requirements.txt](requirements.txt): thư viện phụ thuộc.

## 2. Cài đặt môi trường

Yêu cầu:

- Python 3
- numpy, matplotlib, scipy, pandas

Cài đặt nhanh:

```bash
c:/python314/python.exe -m pip install -r requirements.txt
```

Nếu dùng môi trường ảo (khuyến nghị):

```powershell
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

## 3. Mô hình hệ thống và tham số

Tham số mặc định nằm trong lớp `SimulationParams`:

- Bán kính cell: 300 m
- Số UE: 100 (cấu hình trong khoảng 50-100)
- Tần số: 3.5 GHz
- Băng thông: 100 MHz
- Mật độ nhiễu nhiệt: -174 dBm/Hz
- Noise Figure thu: 7 dB
- Công suất phát ban đầu: 30 dBm
- Giới hạn công suất phát: 10 đến 40 dBm
- Hệ số suy hao đường truyền $n$: 3.2
- Ngưỡng SINR thấp/cao: 10 dB / 25 dB
- Số vòng lặp tối ưu: 8
- Shadowing log-normal: độ lệch chuẩn 6 dB
- Có nhiễu liên cell theo vị trí UE
- Seed ngẫu nhiên: 42 (đảm bảo tái lập)

## 4. Mô hình truyền sóng và SINR

### 4.1. Phân bố UE trong cell

UE được rải đều theo diện tích hình tròn:

- $\theta \sim U(0, 2\pi)$
- $r = R\sqrt{u},\; u \sim U(0,1)$
- $x = r\cos\theta,\; y = r\sin\theta$

### 4.2. Path loss log-distance

Suy hao chính theo công thức:

$$
PL(d) = PL_0 + 10n\log_{10}(d/d_0)
$$

Trong đó:

- $PL_0$: suy hao không gian tự do tại $d_0=1$ m
- $n$: hệ số suy hao môi trường

### 4.3. Shadowing và fading

Để mô hình thực tế hơn, dự án bổ sung:

- Shadowing log-normal theo từng UE (biến thiên chậm theo không gian).
- Fading Rayleigh cho thành phần nhiễu liên cell (biến thiên nhanh).

### 4.4. Nhiễu nhiệt và nhiễu liên cell

Nhiễu nhiệt:

$$
P_{noise,dBm} = N_0 + 10\log_{10}(B) + NF
$$

Nhiễu liên cell:

- Tạo các trạm lân cận theo khoảng cách inter-site.
- Tính công suất nhiễu nhận được tại từng UE từ mỗi trạm lân cận.
- Cộng thêm nhiễu nền hằng số để mô phỏng nền can nhiễu tổng quát.

### 4.5. SINR và throughput

SINR:

$$
\mathrm{SINR} = \frac{P_{signal}}{P_{interference} + P_{noise}}
$$

Throughput Shannon:

$$
C = B\log_2(1 + \mathrm{SINR})
$$

Kết quả throughput được xuất theo Mbps.

## 5. Thuật toán adaptive power control

Ý tưởng chính:

- UE dưới ngưỡng SINR thấp sẽ được tăng công suất.
- UE trên ngưỡng SINR cao sẽ giảm bớt công suất.
- Mức điều chỉnh là điều chỉnh tỉ lệ theo độ lệch ngưỡng (không phải tăng/giảm cố định), giúp phản ánh tốt hơn chênh lệch UE yếu và UE mạnh.
- Luôn giới hạn công suất trong khoảng [10, 40] dBm.

Quy trình lặp:

1. Tính SINR toàn bộ UE.
2. Tăng/giảm công suất theo độ lệch SINR.
3. Cắt ngưỡng công suất.
4. Lặp lại nhiều vòng cho đến khi hội tụ tương đối.

## 6. Chỉ số đánh giá

Hệ thống xuất các KPI trước và sau tối ưu:

- SINR từng UE (dB)
- Throughput từng UE (Mbps)
- Min throughput trước/sau
- Tổng throughput trước/sau
- % cải thiện min throughput
- % cải thiện tổng throughput
- Jain fairness index trước/sau

Jain Fairness Index:

$$
J = \frac{(\sum x_i)^2}{N\sum x_i^2}
$$

với $x_i$ là throughput của UE thứ $i$.

## 7. Biểu đồ đầu ra

Sau khi chạy, chương trình tạo các biểu đồ:

- Heatmap SINR trước tối ưu
- Heatmap SINR sau tối ưu
- Heatmap độ tăng SINR (After - Before)
- CDF throughput trước/sau
- Bar chart tổng throughput trước/sau
- Histogram phân bố SINR

Ngoài kịch bản chính, chương trình còn chạy nhiều kịch bản môi trường và xuất bảng tổng hợp so sánh kịch bản.

## 8. Cách chạy chương trình

Từ thư mục dự án:

```bash
c:/python314/python.exe sim_5g_power_control.py
```

Hoặc khi đã kích hoạt venv:

```bash
python sim_5g_power_control.py
```

## 9. Cấu trúc hàm chính

Luồng `main()`:

1. Khởi tạo tham số
2. Chạy mô phỏng kịch bản chính
3. Tính SINR/throughput trước và sau tối ưu
4. Tính fairness và các KPI
5. Vẽ biểu đồ
6. Xuất CSV
7. Chạy thêm các kịch bản môi trường và xuất bảng tóm tắt

Các hàm quan trọng:

- `generate_users`
- `calculate_distance`
- `path_loss`
- `calculate_sinr`
- `sinr_to_throughput`
- `adaptive_power_control`
- `compute_jain_fairness`
- `run_simulation`
- `run_scenarios_and_export`

## 10. Tùy chỉnh nhanh cho nghiên cứu

có thể chỉnh trong `SimulationParams` để tạo các bối cảnh khác nhau:

- `num_users`
- `path_loss_exponent`
- `shadowing_std_db`
- `constant_interference_dbm`
- `enable_inter_cell_interference`
- `num_neighbor_cells`
- `inter_site_distance_m`
- `neighbor_tx_power_dbm`
- `noise_figure_db`
- `sinr_target_low_db`, `sinr_target_high_db`
- `iterations`, `power_step_up_db`, `power_step_down_db`