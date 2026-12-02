// 4-bit carry look-ahead adder (combinational core)
// Dhyey Bhalala, 2025102024 - VLSI Design course project, Part I
//
// same structure as the transistor-level design:
//   P/G block : p_i = a_i ^ b_i , g_i = a_i & b_i
//   CLA block : every carry written out from p, g and c0 (no rippling)
//   sum block : s_i = p_i ^ c_i
module cla4 (
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire       c0,
    output wire [3:0] s,
    output wire       c4
);
    // propagate and generate
    wire [3:0] p = a ^ b;
    wire [3:0] g = a & b;

    // group propagate (PG1 = P1P0, PG2 = P2P1P0, PG3 = P3P2P1P0)
    wire pg1 = p[1] & p[0];
    wire pg2 = p[2] & p[1] & p[0];
    wire pg3 = p[3] & p[2] & p[1] & p[0];

    // carries: C(k) = G(k-1:0) + PG(k-1)*C0  (the c0 term is kept separate, like in the domino gates)
    wire c1 = g[0] | (p[0] & c0);
    wire c2 = g[1] | (p[1] & g[0]) | (pg1  & c0);
    wire c3 = g[2] | (p[2] & g[1]) | (p[2] & p[1] & g[0]) | (pg2  & c0);
    assign c4 = g[3] | (p[3] & g[2]) | (p[3] & p[2] & g[1]) | (p[3] & p[2] & p[1] & g[0]) | (pg3  & c0);

    // sums
    assign s = p ^ {c3, c2, c1, c0};
endmodule
