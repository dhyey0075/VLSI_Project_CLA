// Boolean-board wrapper for the registered 4-bit CLA (Part I on FPGA)
// Dhyey Bhalala, 2025102024 - VLSI Design course project, Part III
//
// CONTROLS
//   SW[3:0]  = A        SW[7:4] = B        SW[8] = C0          (manual mode)
//   SW[15]   = 0 manual (switches drive the adder) / 1 auto (built-in test pattern)
//   SW[14]   = auto pattern: 0 = handout worst case A=1111, B=0000, C0 toggling every clock
//                            1 = counter through all 512 {A,B,C0} (C0 is the LSB)
//   SW[13:12]= adder clock: 00 = 1 MHz, 01 = 10 MHz, 1x = 1 Hz (slow, to watch on the LEDs)
//   BTN0     = reset (also clears the error flag)
// OUTPUTS
//   LED[3:0] = S3..S0, LED4 = C4, LED11 = checker OK, LED12 = adder clock, LED13 = auto mode,
//   LED15 = ERROR (sticky: an on-chip checker compares every result with A+B+C0)
//   left display : A  B  C0  -     right display : -  -  result(hex, 2 digits = {C4,S})
//   (the displayed A, B, C0 are the vector the displayed result belongs to)
// SCOPE (Pmod A, pins 1-4 top row, 7-10 bottom row, GND = pin 5/11)
//   JA1 = adder clock   JA2 = C0 (in the input flop)   JA3 = S0   JA4 = S1
//   JA7 = S2            JA8 = S3                       JA9 = C4   JA10 = ERROR
//   Pmod B: JB1-JB4 = A0..A3, JB7-JB10 = B0..B3 (as held in the input flops)
module fpga_cla4 (
    input  wire        clk,          // 100 MHz, pin F14
    input  wire [15:0] sw,
    input  wire [3:0]  btn,
    output wire [15:0] led,
    output wire [3:0]  an0,
    output wire [7:0]  seg0,
    output wire [3:0]  an1,
    output wire [7:0]  seg1,
    output wire [7:0]  ja,           // ja[0..3] = JA1..JA4, ja[4..7] = JA7..JA10
    output wire [7:0]  jb
);
    // ---------------- adder clock: divided from 100 MHz (toggle flop), on a global buffer
    reg  [25:0] div_cnt = 26'd0;
    reg         clk_div = 1'b0;
    wire [25:0] div_max = sw[13] ? 26'd49_999_999 :     // 1 Hz
                          sw[12] ? 26'd4 :              // 10 MHz
                                   26'd49;              // 1 MHz
    always @(posedge clk) begin
        if (div_cnt >= div_max) begin div_cnt <= 26'd0; clk_div <= ~clk_div; end
        else                          div_cnt <= div_cnt + 1'b1;
    end
    wire clk_dut;
    BUFG u_bufg (.I(clk_div), .O(clk_dut));

    wire rst_n = ~btn[0];

    // ---------------- test pattern generator (adder clock domain)
    reg [8:0] cnt;
    reg       tog;
    always @(posedge clk_dut or negedge rst_n) begin
        if (!rst_n) begin cnt <= 9'd0; tog <= 1'b0; end
        else        begin cnt <= cnt + 1'b1; tog <= ~tog; end
    end
    wire       auto = sw[15];
    wire [8:0] vec  = !auto  ? {sw[3:0], sw[7:4], sw[8]} :   // {A, B, C0}
                      sw[14] ? cnt :
                               {4'b1111, 4'b0000, tog};

    // ---------------- the design under test (the same cla4_top as in simulation)
    wire [3:0] sum;
    wire       cout;
    cla4_top u_dut (.clk(clk_dut), .rst_n(rst_n), .a(vec[8:5]), .b(vec[4:1]), .c0(vec[0]),
                    .sum(sum), .cout(cout));

    // ---------------- on-chip checker: h1 = what the input flops hold, h2 = one cycle older
    reg [8:0] h1, h2;
    reg [1:0] vcnt;
    reg       err;
    wire [4:0] expected = h2[8:5] + h2[4:1] + h2[0];
    always @(posedge clk_dut or negedge rst_n) begin
        if (!rst_n) begin h1 <= 9'd0; h2 <= 9'd0; vcnt <= 2'd0; err <= 1'b0; end
        else begin
            h1 <= vec;
            h2 <= h1;
            if (vcnt != 2'd3) vcnt <= vcnt + 1'b1;
            if (vcnt >= 2'd2 && {cout, sum} != expected) err <= 1'b1;
        end
    end

    // ---------------- LEDs
    assign led[3:0]   = sum;
    assign led[4]     = cout;
    assign led[10:5]  = 6'd0;
    assign led[11]    = (vcnt == 2'd3) & ~err;
    assign led[12]    = clk_div;
    assign led[13]    = auto;
    assign led[14]    = 1'b0;
    assign led[15]    = err;

    // ---------------- 7-segment displays (display 1: inputs, display 0: result)
    seg7_mux4 u_disp1 (.clk(clk), .digits({h2[8:5], h2[4:1], 3'd0, h2[0], 4'd0}),
                       .blank(4'b0001), .an(an1), .seg(seg1));
    seg7_mux4 u_disp0 (.clk(clk), .digits({8'd0, 3'd0, cout, sum}),
                       .blank(4'b1100), .an(an0), .seg(seg0));

    // ---------------- Pmod outputs for the oscilloscope
    assign ja = {err, cout, sum[3], sum[2], sum[1], sum[0], h1[0], clk_div};
    assign jb = {h1[4:1], h1[8:5]};
endmodule
