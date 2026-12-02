// SIMD-reconfigurable 8-bit adder (combinational core)
// Dhyey Bhalala, 2025102024 - VLSI Design course project, Part II / III
//
// same structure as the transistor-level design of Part II:
//   CLA0 (low half)  : bits 3..0, carry-in = cin
//   gating cell      : cin1 = c4_lo AND (NOT simd_mode)   (NAND2 + INV in the layout)
//   CLA1 (high half) : bits 7..4, carry-in = cin1
//
//   simd_mode = 0 : one 8-bit adder,   {cout, s} = a + b + cin
//   simd_mode = 1 : two 4-bit adders,  {cout_lo, s[3:0]} = a[3:0] + b[3:0] + cin
//                                      {cout,    s[7:4]} = a[7:4] + b[7:4]   (carry-in forced to 0)
module simd_adder8 (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire       cin,
    input  wire       simd_mode,
    output wire [7:0] s,
    output wire       cout_lo,     // carry out of the low half (C4 of CLA0)
    output wire       cout         // carry out of the high half (C8, or C4 of CLA1)
);
    wire cin1;                     // carry-in of the high half, after the gating cell

    // low half: exactly the Part I cla4
    cla4 u_cla_lo (.a(a[3:0]), .b(b[3:0]), .c0(cin),  .s(s[3:0]), .c4(cout_lo));

    // carry-gating cell
    assign cin1 = cout_lo & ~simd_mode;

    // high half: the same cla4, fed from the gating cell
    cla4 u_cla_hi (.a(a[7:4]), .b(b[7:4]), .c0(cin1), .s(s[7:4]), .c4(cout));
endmodule
