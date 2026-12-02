// registered 4-bit CLA, Fig. 1(i) of the handout
// Dhyey Bhalala, 2025102024 - VLSI Design course project, Part I
//
// a, b, c0 are captured by the input flops at a rising edge, the CLA works on them during that
// cycle, and the output flops capture sum and cout at the next rising edge (one cycle latency,
// same as the TSPC version in SPICE). rst_n is an asynchronous active-low reset (handy on the FPGA).

module cla4_top (
    input  wire clk,
    input  wire rst_n,
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire c0,
    output reg [3:0] sum,
    output reg cout
);

    // input flops
    reg [3:0] a_r, b_r;
    reg c0_r;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_r  <= 4'b0;
            b_r  <= 4'b0;
            c0_r <= 1'b0;
        end 
        else begin
            a_r  <= a;
            b_r  <= b;
            c0_r <= c0;
        end
    end

    // the adder
    wire [3:0] s_w;
    wire c4_w;
    cla4 u_cla4 (.a(a_r), .b(b_r), .c0(c0_r), .s(s_w), .c4(c4_w));

    // output flops
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sum  <= 4'b0;
            cout <= 1'b0;
        end else begin
            sum  <= s_w;
            cout <= c4_w;
        end
    end

endmodule
