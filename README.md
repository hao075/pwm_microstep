# Điều khiển vi bước động cơ bước NEMA 17 dùng PWM trên FPGA (Digilent Arty A7-35T)

Dự án **Thực tập cơ sở 2** (Học viện Kỹ thuật Mật mã — Khoa Điện tử Vi mạch, Bộ môn Điện tử Máy tính) thiết kế hệ thống điều khiển vòng hở ở chế độ **vi bước 1/8** theo quy luật Sin/Cos cho động cơ bước lưỡng cực NEMA 17, hiện thực hóa **thuần bằng Verilog trên Xilinx Vivado 2022.2** (không sử dụng bộ xử lý nhúng MicroBlaze hay Vitis IDE)[cite: 31, 35, 36, 48, 49].

- **Sinh viên thực hiện:** Nguyễn Văn Hào — DT070215[cite: 31]
- **Giảng viên hướng dẫn:** ThS. Nguyễn Thanh Ngọc[cite: 31]
- **Ngày hoàn thành:** 22/12/2026[cite: 31]

## Tổng quan kiến trúc

Module đỉnh `PWM_Stepper` chạy trực tiếp trên FPGA Artix-7 (`XC7A35TICSG324-1L`, xung nhịp `100 MHz`) gồm 6 khối chính[cite: 35, 42, 43, 48]:

1. **Bộ đếm PWM 12-bit:** đếm `0..4095`, tạo chu kỳ `40,96 µs` (~`24,414 kHz` siêu âm)[cite: 38, 42, 49].
2. **Bộ tạo xung bước:** đếm `STEP_CLKS = 50000` xung clock (`500 µs` / vi bước, `1600` vi bước/vòng `360°` với góc bước cơ bản `1,8°`)[cite: 35, 36, 42, 43, 49].
3. **Máy trạng thái (FSM):** chu trình `FWD` (1600 vi bước) → `P1` (dừng 1 s) → `REV` (1600 vi bước) → `P2` (dừng 1 s)[cite: 36, 42, 43, 49, 50].
4. **Bảng tra Sin/Cos 1/8:** LUT 8 phần tử `sin_lut[8] = {0, 799, 1567, 2276, 2896, 3406, 3784, 4017}` (kèm đỉnh `4096` khi `cos` đạt cực đại) và bộ chọn 4 góc phần tư[cite: 36, 39, 42, 43, 49].
5. **Khối nhân `DUTY_SCALE` & thanh ghi chốt:** `duty = floor(amp * 2750 / 4096)` (~67% thang đo), chốt đồng thời `duty_a`, `duty_b` và mã hướng tại `pwm_cnt == 4095` để tránh cắt xung giữa chu kỳ[cite: 39, 42, 43, 50].
6. **Bộ so sánh PWM:** tạo hai kênh `pwm0_0` (`ENA`) và `pwm0_1` (`ENB`) cùng 4 bit hướng `motor_in_tri_o` (`IN1..IN4`)[cite: 35, 42, 43, 44].

## Phần cứng & đấu nối

| Thiết bị / Thành phần | Thông số chính |
| :--- | :--- |
| Kit FPGA | Digilent Arty A7-35T (`XC7A35TICSG324-1L`), clock `100 MHz` (`E3`), reset `CK_RST` (`C2`, tích cực thấp)[cite: 35, 40, 43, 44] |
| Driver công suất | Mạch cầu H đôi L298N (tháo 2 jumper `ENA`, `ENB`; nối chung `GND` với `JA5`)[cite: 40, 41, 43, 44, 45] |
| Động cơ bước | NEMA 17 (`KH42JM2B217A`), `1,8°`/bước, `5,06 V`, `1,1 A`/pha (`R_cuộn` ước tính `~4,6 Ω`)[cite: 37, 39, 45] |
| Nguồn công suất | DC `12 V - 2 A` cấp cho L298N; kit Arty A7 cấp nguồn riêng qua micro-USB[cite: 35, 40, 45] |

### Ánh xạ chân Pmod JA (`LVCMOS33`)

| Cổng `PWM_Stepper` | Chân FPGA | Pmod JA | Chân L298N | Chức năng |
| :--- | :---: | :---: | :---: | :--- |
| `clk_100MHz` | `E3` | — | — | Xung nhịp 100 MHz[cite: 40, 43, 44] |
| `reset_rtl_0` | `C2` | `CK_RST` | — | Reset tích cực thấp[cite: 40, 43, 44] |
| `pwm0_0` | `G13` | `JA1` | `ENA` | PWM pha A[cite: 40, 43, 44] |
| `motor_in_tri_o[0]` | `B11` | `JA2` | `IN1` | Chiều dòng pha A (+)[cite: 40, 43, 44] |
| `motor_in_tri_o[1]` | `A11` | `JA3` | `IN2` | Chiều dòng pha A (-)[cite: 40, 43, 44] |
| `motor_in_tri_o[2]` | `D12` | `JA4` | `IN3` | Chiều dòng pha B (+)[cite: 40, 43, 44] |
| `motor_in_tri_o[3]` | `D13` | `JA7` | `IN4` | Chiều dòng pha B (-)[cite: 40, 43, 44] |
| `pwm0_1` | `B18` | `JA8` | `ENB` | PWM pha B[cite: 40, 43, 44] |
| `GND` | — | `JA5` | `GND` | Mass chung[cite: 40, 43, 44, 45] |




https://github.com/user-attachments/assets/0982e28f-550e-41f2-aefa-542b97c4cd42

## Cấu trúc thư mục
```text
.
├── README.md
├── .gitignore
├── rtl/
│   └── PWM_Stepper.v
├── sim/
│   └── tb_PWM_Stepper.v
├── constraints/
│   └── PWM_Stepper.xdc
├── docs/
│   ├── Bao_cao_Dieu_khien_vi_buoc_NEMA17_Verilog_Vivado.pdf
│   ├── main.tex
│   ├── logo_kma.png
│   └── images/
│       └── hinh1.png ... hinh9.png
└── results/
    ├── utilization_summary.txt
    └── timing_summary.txt
