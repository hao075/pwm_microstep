`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: PWM_Stepper
// Dieu khien vi buoc 1/8 dong co buoc NEMA 17 qua L298N, thuan RTL
//  - PWM 4096 clk @100 MHz = 24,414 kHz
//  - 32 trang thai / chu ky dien, bang sin 1/4 chu ky (8 gia tri)
//  - 1600 vi buoc thuan, dung 1 s, 1600 vi buoc nguoc, dung 1 s
//////////////////////////////////////////////////////////////////////////////////
module PWM_Stepper #(
    parameter STEP_CLKS  = 50_000,        // 500 us @ 100 MHz
    parameter PAUSE_CLKS = 100_000_000,   // 1 s
    parameter STEPS_REV  = 1600,          // 200 buoc x 8 vi buoc
    parameter DUTY_SCALE = 2750           // gioi han dong (4096 = 100 %)
)(
    input  wire       clk_100MHz,
    input  wire       reset_rtl_0,        // nut CK_RST, tich cuc thap
    output wire       pwm0_0,             // JA1 -> ENA
    output wire       pwm0_1,             // JA8 -> ENB
    output reg  [3:0] motor_in_tri_o      // {IN4, IN3, IN2, IN1}
);
    wire rstn = reset_rtl_0;

    // ---------------- Bo dem PWM 12 bit: 4096 clk ----------------
    reg [11:0] pwm_cnt = 12'd0;
    always @(posedge clk_100MHz)
        pwm_cnt <= pwm_cnt + 1'b1;

    // ---------------- Xung buoc moi 500 us ----------------
    reg [15:0] tick_cnt = 16'd0;
    wire       tick = (tick_cnt == STEP_CLKS - 1);
    always @(posedge clk_100MHz) begin
        if (!rstn || tick) tick_cnt <= 16'd0;
        else               tick_cnt <= tick_cnt + 1'b1;
    end

    // ---------------- FSM: thuan - dung - nguoc - dung ----------------
    localparam FWD = 2'd0, P1 = 2'd1, REV = 2'd2, P2 = 2'd3;
    reg [1:0]  state     = FWD;
    reg [10:0] step_cnt  = 11'd0;
    reg [26:0] pause_cnt = 27'd0;
    reg [4:0]  idx       = 5'd0;       // trang thai vi buoc 0..31

    always @(posedge clk_100MHz) begin
        if (!rstn) begin
            state     <= FWD;
            step_cnt  <= 11'd0;
            pause_cnt <= 27'd0;
            idx       <= 5'd0;
        end else begin
            case (state)
                FWD: if (tick) begin
                    idx <= idx + 1'b1;
                    if (step_cnt == STEPS_REV - 1) begin
                        step_cnt <= 11'd0;
                        state    <= P1;
                    end else
                        step_cnt <= step_cnt + 1'b1;
                end
                P1: begin
                    if (pause_cnt == PAUSE_CLKS - 1) begin
                        pause_cnt <= 27'd0;
                        state     <= REV;
                    end else
                        pause_cnt <= pause_cnt + 1'b1;
                end
                REV: if (tick) begin
                    idx <= idx - 1'b1;
                    if (step_cnt == STEPS_REV - 1) begin
                        step_cnt <= 11'd0;
                        state    <= P2;
                    end else
                        step_cnt <= step_cnt + 1'b1;
                end
                P2: begin
                    if (pause_cnt == PAUSE_CLKS - 1) begin
                        pause_cnt <= 27'd0;
                        state     <= FWD;
                    end else
                        pause_cnt <= pause_cnt + 1'b1;
                end
            endcase
        end
    end

    // ---------------- Bang sin 1/4 chu ky ----------------
    // lut[k] = round(4096 * sin(k * 11,25 do)), k = 0..7; k = 8 -> dinh 4096
    function [12:0] lut;
        input [3:0] k;
        begin
            case (k)
                4'd0:    lut = 13'd0;
                4'd1:    lut = 13'd799;
                4'd2:    lut = 13'd1567;
                4'd3:    lut = 13'd2276;
                4'd4:    lut = 13'd2896;
                4'd5:    lut = 13'd3406;
                4'd6:    lut = 13'd3784;
                4'd7:    lut = 13'd4017;
                default: lut = 13'd4096;
            endcase
        end
    endfunction

    wire [1:0]  quad = idx[4:3];
    wire [2:0]  s    = idx[2:0];
    wire [12:0] v_s  = lut({1'b0, s});            // lut[s]
    wire [12:0] v_cs = lut(4'd8 - {1'b0, s});     // lut[8-s], s = 0 -> 4096

    reg [12:0] amp_a, amp_b;
    reg [3:0]  dir;
    always @(*) begin
        case (quad)
            2'd0: begin amp_a = v_s;  amp_b = v_cs; dir = 4'b0101; end // 0x05
            2'd1: begin amp_a = v_cs; amp_b = v_s;  dir = 4'b1001; end // 0x09
            2'd2: begin amp_a = v_s;  amp_b = v_cs; dir = 4'b1010; end // 0x0A
            2'd3: begin amp_a = v_cs; amp_b = v_s;  dir = 4'b0110; end // 0x06
            default: begin amp_a = 13'd0; amp_b = 13'd0; dir = 4'b0000; end
        endcase
    end

    // ---------------- Nhan DUTY_SCALE, dang ky dau ra ----------------
    reg [11:0] duty_a = 12'd0;
    reg [11:0] duty_b = 12'd0;
   always @(posedge clk_100MHz) begin
    motor_in_tri_o <= dir;
    if (pwm_cnt == 12'd4095) begin          // chot duty o cuoi chu ky PWM
        duty_a <= (amp_a * DUTY_SCALE) >> 12;
        duty_b <= (amp_b * DUTY_SCALE) >> 12;
    end
end

    // ---------------- Tao xung PWM ----------------
    assign pwm0_0 = (pwm_cnt < duty_a);
    assign pwm0_1 = (pwm_cnt < duty_b);

endmodule