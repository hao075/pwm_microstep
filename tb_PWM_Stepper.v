`timescale 1ns / 1ps
module tb_PWM_Stepper;
    reg        clk  = 1'b0;
    reg        rstn = 1'b0;
    wire       pwm0_0, pwm0_1;
    wire [3:0] motor_in_tri_o;

    PWM_Stepper #(
        .STEP_CLKS (50_000),      // rut ngan: 2 us thay vi 500 us
        .PAUSE_CLKS(5000),     // rut ngan: 50 us thay vi 1 s
        .STEPS_REV (1600),
        .DUTY_SCALE(2750)
    ) dut (
        .clk_100MHz    (clk),
        .reset_rtl_0   (rstn),
        .pwm0_0        (pwm0_0),
        .pwm0_1        (pwm0_1),
        .motor_in_tri_o(motor_in_tri_o)
    );

    always #5 clk = ~clk;                 // 100 MHz

    initial begin
    $timeformat(-9, 0, " ns", 12);
        #100 rstn = 1'b1;
        #17_000_000 $finish;              // 30 ms: khoang 4 chu trinh
    end

    // Do chu ky PWM kenh B (ky vong 40960 ns)
    real    t_prev = 0.0;
    integer n = 0;
    always @(posedge pwm0_1) begin
        if (t_prev != 0.0 && n < 3) begin
            $display("Chu ky PWM kenh B = %0.1f ns (ky vong 40960 ns)", $realtime - t_prev);
            n = n + 1;
        end
        t_prev = $realtime;
    end

    // Kiem tra idx tai cac lan dung (ky vong idx = 0 sau 1600 buoc)
    always @(dut.state) begin
        if (dut.state == 2'd1 || dut.state == 2'd3)
            $display("t = %0t ns, state = %0d, idx = %0d (ky vong 0)", $time, dut.state, dut.idx);
    end
endmodule