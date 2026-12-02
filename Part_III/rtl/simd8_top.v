// registered SIMD 8-bit adder (same arrangement as the Part II circuit)
// Dhyey Bhalala, 2025102024 - VLSI Design course project, Part II / III
//
// a, b, cin and simd_mode are captured by the input flops at a rising edge, the adder works on
// them during that cycle, and the output flops capture sum, cout_lo and cout at the next rising
// edge (one cycle latency, same as the TSPC version in SPICE). simd_mode is registered too, so it
// is clean and constant for the whole evaluation. rst_n is an asynchronous active-low reset.
module simd8_top (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire       cin,
    input  wire       simd_mode,
    output reg  [7:0] sum,
    output reg        cout_lo,
    output reg        cout
);
    // input flops
    reg [7:0] a_r, b_r;
    reg       cin_r, mode_r;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_r    <= 8'b0;
            b_r    <= 8'b0;
            cin_r  <= 1'b0;
            mode_r <= 1'b0;
        end else begin
            a_r    <= a;
            b_r    <= b;
            cin_r  <= cin;
            mode_r <= simd_mode;
        end
    end

    // the adder
    wire [7:0] s_w;
    wire       clo_w, co_w;
    simd_adder8 u_add (.a(a_r), .b(b_r), .cin(cin_r), .simd_mode(mode_r),
                       .s(s_w), .cout_lo(clo_w), .cout(co_w));

    // output flops
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sum     <= 8'b0;
            cout_lo <= 1'b0;
            cout    <= 1'b0;
        end else begin
            sum     <= s_w;
            cout_lo <= clo_w;
            cout    <= co_w;
        end
    end
endmodule
