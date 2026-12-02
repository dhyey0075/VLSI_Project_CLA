// helper blocks for the Boolean-board wrappers (Part III)
// Dhyey Bhalala, 2025102024 - VLSI Design course project
//
//   hex7seg       : 4-bit value -> 7-segment pattern (active low, seg[0]=a ... seg[6]=g, seg[7]=dp)
//   seg7_mux4     : drives one 4-digit display (common anode, anodes active low), scans the digits
//   btn_toggle    : synchroniser + debounce for a push button, flips an output on every press
//   sync2         : two-flop synchroniser for a held button

module hex7seg (
    input  wire [3:0] x,
    input  wire       blank,
    output reg  [6:0] seg_n          // active low {g,f,e,d,c,b,a}
);
    reg [6:0] on;                    // active high {g,f,e,d,c,b,a}
    always @(*) begin
        case (x)
            4'h0: on = 7'h3F; 4'h1: on = 7'h06; 4'h2: on = 7'h5B; 4'h3: on = 7'h4F;
            4'h4: on = 7'h66; 4'h5: on = 7'h6D; 4'h6: on = 7'h7D; 4'h7: on = 7'h07;
            4'h8: on = 7'h7F; 4'h9: on = 7'h6F; 4'hA: on = 7'h77; 4'hB: on = 7'h7C;
            4'hC: on = 7'h39; 4'hD: on = 7'h5E; 4'hE: on = 7'h79; default: on = 7'h71;
        endcase
        seg_n = blank ? 7'h7F : ~on;
    end
endmodule

// d3 is the leftmost digit, d0 the rightmost (an[0] is assumed to be the rightmost digit)
module seg7_mux4 (
    input  wire        clk,          // 100 MHz
    input  wire [15:0] digits,       // {d3, d2, d1, d0}
    input  wire [3:0]  blank,        // 1 = digit off
    output reg  [3:0]  an,           // active low
    output wire [7:0]  seg           // active low, seg[7] = decimal point (kept off)
);
    reg [16:0] refresh = 17'd0;      // 100 MHz / 2^15 per digit ~ 3 kHz, whole display ~ 760 Hz
    always @(posedge clk) refresh <= refresh + 1'b1;
    wire [1:0] sel = refresh[16:15];

    reg [3:0] cur;
    reg       cur_blank;
    always @(*) begin
        case (sel)
            2'd0: begin an = 4'b1110; cur = digits[3:0];   cur_blank = blank[0]; end
            2'd1: begin an = 4'b1101; cur = digits[7:4];   cur_blank = blank[1]; end
            2'd2: begin an = 4'b1011; cur = digits[11:8];  cur_blank = blank[2]; end
            default: begin an = 4'b0111; cur = digits[15:12]; cur_blank = blank[3]; end
        endcase
    end
    wire [6:0] s;
    hex7seg u_hex (.x(cur), .blank(cur_blank), .seg_n(s));
    assign seg = {1'b1, s};
endmodule

module btn_toggle #(parameter [19:0] DEB = 20'd999_999) (   // 10 ms at 100 MHz
    input  wire clk,
    input  wire btn,
    output reg  q = 1'b0
);
    reg s0 = 0, s1 = 0, stable = 0, stable_d = 0;
    reg [19:0] cnt = 0;
    always @(posedge clk) begin
        s0 <= btn; s1 <= s0;
        if (s1 == stable) cnt <= 0;
        else if (cnt == DEB) begin stable <= s1; cnt <= 0; end
        else cnt <= cnt + 1'b1;
        stable_d <= stable;
        if (stable & ~stable_d) q <= ~q;          // flip on every press
    end
endmodule

module sync2 (
    input  wire clk,
    input  wire d,
    output reg  q = 1'b0
);
    reg s0 = 1'b0;
    always @(posedge clk) begin s0 <= d; q <= s0; end
endmodule
