// Boolean-board wrapper for the registered SIMD 8-bit adder (Part II on FPGA)
// Dhyey Bhalala, 2025102024 - VLSI Design course project, Part III
//
// CONTROLS
//   BTN0 = reset (also clears the error flag)
//   BTN1 = Cin (held = 1)                                   (manual mode)
//   BTN2 = press to toggle SIMD_MODE   (LED14 shows it: off = 8-bit, on = dual 4-bit)
//   BTN3 = press to toggle AUTO mode   (LED13 shows it)
//   manual mode : SW[7:0] = A, SW[15:8] = B, adder clock 1 MHz
//   auto mode   : the switches are free, so they set the test:
//       SW[1:0] = adder clock: 00 = 1 MHz, 01 = 10 MHz, 1x = 1 Hz
//       SW[3:2] = pattern:
//          00 : handout worst case  A=FF, B=00, Cin toggling every clock, mode = SIMD_MODE (BTN2)
//          01 : gating demo         A=FF, B=00, Cin=1, SIMD_MODE toggling every clock
//          10 : exhaustive counter  over all {mode, A, B, Cin} (2^18 vectors, Cin is the LSB)
//          11 : pseudo-random       18-bit LFSR for {A, B, Cin, mode}
// OUTPUTS
//   LED[7:0] = S7..S0, LED8 = COUT_LO (C4 of the low half), LED9 = COUT (C8 / C4 of the high half)
//   LED11 = checker OK, LED12 = adder clock, LED13 = auto, LED14 = SIMD_MODE, LED15 = ERROR (sticky)
//   left display : A(2 hex digits) B(2 hex digits)   right display : mode  Cin  S(2 hex digits)
// SCOPE (Pmod A, pins 1-4 top row, 7-10 bottom row, GND = pin 5/11)
//   JA1 = adder clock   JA2 = Cin (input flop)   JA3 = SIMD_MODE (input flop)   JA4 = S3
//   JA7 = COUT_LO       JA8 = S7                 JA9 = COUT                     JA10 = ERROR
//   Pmod B: JB1-JB4 = S0, S1, S2, S4   JB7-JB9 = S5, S6, C_in1 (high-half carry-in, the gating cell output)
module fpga_simd8 (
    input  wire        clk,          // 100 MHz, pin F14
    input  wire [15:0] sw,
    input  wire [3:0]  btn,
    output wire [15:0] led,
    output wire [3:0]  an0,
    output wire [7:0]  seg0,
    output wire [3:0]  an1,
    output wire [7:0]  seg1,
    output wire [7:0]  ja,
    output wire [7:0]  jb
);
    // ---------------- buttons (100 MHz domain)
    wire cin_btn, mode_t, auto_t;
    sync2      u_s1 (.clk(clk), .d(btn[1]), .q(cin_btn));
    btn_toggle u_t2 (.clk(clk), .btn(btn[2]), .q(mode_t));
    btn_toggle u_t3 (.clk(clk), .btn(btn[3]), .q(auto_t));

    // ---------------- adder clock
    wire [1:0]  rate = auto_t ? sw[1:0] : 2'b00;
    reg  [25:0] div_cnt = 26'd0;
    reg         clk_div = 1'b0;
    wire [25:0] div_max = rate[1] ? 26'd49_999_999 :    // 1 Hz
                          rate[0] ? 26'd4 :             // 10 MHz
                                    26'd49;             // 1 MHz
    always @(posedge clk) begin
        if (div_cnt >= div_max) begin div_cnt <= 26'd0; clk_div <= ~clk_div; end
        else                          div_cnt <= div_cnt + 1'b1;
    end
    wire clk_dut;
    BUFG u_bufg (.I(clk_div), .O(clk_dut));

    wire rst_n = ~btn[0];

    // ---------------- test pattern generator; vectors are {A[7:0], B[7:0], Cin, mode}
    reg [17:0] cnt;
    reg [17:0] lfsr;
    reg        tog;
    always @(posedge clk_dut or negedge rst_n) begin
        if (!rst_n) begin cnt <= 18'd0; lfsr <= 18'd1; tog <= 1'b0; end
        else begin
            cnt  <= cnt + 1'b1;
            lfsr <= {lfsr[16:0], lfsr[17] ^ lfsr[10]};    // x^18 + x^11 + 1, maximal length
            tog  <= ~tog;
        end
    end
    reg [17:0] vec;
    always @(*) begin
        if (!auto_t) vec = {sw[7:0], sw[15:8], cin_btn, mode_t};
        else case (sw[3:2])
            2'b00:   vec = {8'hFF, 8'h00, tog,  mode_t};
            2'b01:   vec = {8'hFF, 8'h00, 1'b1, tog};
            2'b10:   vec = {cnt[16:9], cnt[8:1], cnt[0], cnt[17]};
            default: vec = lfsr;
        endcase
    end

    // ---------------- the design under test (the same simd8_top as in simulation)
    wire [7:0] sum;
    wire       cout_lo, cout;
    simd8_top u_dut (.clk(clk_dut), .rst_n(rst_n), .a(vec[17:10]), .b(vec[9:2]), .cin(vec[1]),
                     .simd_mode(vec[0]), .sum(sum), .cout_lo(cout_lo), .cout(cout));

    // ---------------- on-chip checker (plain arithmetic reference, as in tb_simd8)
    reg [17:0] h1, h2;
    reg [1:0]  vcnt;
    reg        err;
    wire [4:0] lo   = h2[13:10] + h2[5:2] + h2[1];
    wire [8:0] full = h2[17:10] + h2[9:2] + h2[1];
    wire [4:0] hi   = h2[17:14] + h2[9:6];
    wire [9:0] expected = (h2[0] == 1'b0) ? {full[8], lo[4], full[7:0]}
                                          : {hi[4],   lo[4], hi[3:0], lo[3:0]};
    always @(posedge clk_dut or negedge rst_n) begin
        if (!rst_n) begin h1 <= 18'd0; h2 <= 18'd0; vcnt <= 2'd0; err <= 1'b0; end
        else begin
            h1 <= vec;
            h2 <= h1;
            if (vcnt != 2'd3) vcnt <= vcnt + 1'b1;
            if (vcnt >= 2'd2 && {cout, cout_lo, sum} != expected) err <= 1'b1;
        end
    end

    // high-half carry-in as the gating cell produces it (from the vector in the input flops),
    // only for the scope; it is the same AND as inside simd_adder8
    wire [4:0] lo_now = h1[13:10] + h1[5:2] + h1[1];
    wire       cin1_scope = lo_now[4] & ~h1[0];

    // ---------------- LEDs
    assign led[7:0] = sum;
    assign led[8]   = cout_lo;
    assign led[9]   = cout;
    assign led[10]  = 1'b0;
    assign led[11]  = (vcnt == 2'd3) & ~err;
    assign led[12]  = clk_div;
    assign led[13]  = auto_t;
    assign led[14]  = mode_t;
    assign led[15]  = err;

    // ---------------- 7-segment displays (display 1: A B, display 0: mode Cin S)
    seg7_mux4 u_disp1 (.clk(clk), .digits({h2[17:10], h2[9:2]}),
                       .blank(4'b0000), .an(an1), .seg(seg1));
    seg7_mux4 u_disp0 (.clk(clk), .digits({3'd0, h2[0], 3'd0, h2[1], sum}),
                       .blank(4'b0000), .an(an0), .seg(seg0));

    // ---------------- Pmod outputs for the oscilloscope
    assign ja = {err, cout, sum[7], cout_lo, sum[3], h1[0], h1[1], clk_div};
    assign jb = {1'b0, cin1_scope, sum[6], sum[5], sum[4], sum[2], sum[1], sum[0]};
endmodule
