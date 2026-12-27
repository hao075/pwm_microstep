## Xung nhip 100 MHz va reset (CK_RST, tich cuc thap)
set_property -dict { PACKAGE_PIN E3  IOSTANDARD LVCMOS33 } [get_ports clk_100MHz]
set_property -dict { PACKAGE_PIN C2  IOSTANDARD LVCMOS33 } [get_ports reset_rtl_0]
create_clock -period 10.000 -name sys_clk_pin -waveform {0 5} [get_ports clk_100MHz]

## 2 kenh PWM ra Pmod JA1 va JA8 -> ENA, ENB cua L298N
set_property -dict { PACKAGE_PIN G13 IOSTANDARD LVCMOS33 } [get_ports pwm0_0]
set_property -dict { PACKAGE_PIN B18 IOSTANDARD LVCMOS33 } [get_ports pwm0_1]

## 4 chan huong ra Pmod JA2, JA3, JA4, JA7 -> IN1, IN2, IN3, IN4
set_property -dict { PACKAGE_PIN B11 IOSTANDARD LVCMOS33 } [get_ports {motor_in_tri_o[0]}]
set_property -dict { PACKAGE_PIN A11 IOSTANDARD LVCMOS33 } [get_ports {motor_in_tri_o[1]}]
set_property -dict { PACKAGE_PIN D12 IOSTANDARD LVCMOS33 } [get_ports {motor_in_tri_o[2]}]
set_property -dict { PACKAGE_PIN D13 IOSTANDARD LVCMOS33 } [get_ports {motor_in_tri_o[3]}]