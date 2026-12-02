// testbench for the 4-bit CLA (Part I)
// Dhyey Bhalala, 2025102024 - VLSI Design course project, Part III
//
// section 1 (0 - 200 ns)      : combinational cla4, 10 named vectors, 20 ns each (for the screenshot)
// section 2 (200 ns - ~1.3 us): combinational cla4, all 512 combinations of a, b, c0, checked against a+b+c0
// section 3 (from ~1.3 us)    : registered cla4_top, the same named vectors (screenshot), then all
//                               512 combinations in a shuffled order. A vector applied before edge k is
//                               taken by the input flops at edge k and appears on the output flops after
//                               edge k+1, so each result is checked two clock edges later.
// test_name holds the name of the current vector: show it in the waveform with radix ASCII.
`timescale 1ns/1ps
module tb_cla4;
    // ---------------- combinational DUT
    reg  [3:0] a, b;
    reg        c0;
    wire [3:0] s;
    wire       c4;
    cla4 dut_comb (.a(a), .b(b), .c0(c0), .s(s), .c4(c4));

    // ---------------- registered DUT
    reg        clk = 0;
    reg        rst_n = 0;
    reg  [3:0] ta = 0, tb = 0;
    reg        tc0 = 0;
    wire [3:0] sum;
    wire       cout;
    cla4_top dut_top (.clk(clk), .rst_n(rst_n), .a(ta), .b(tb), .c0(tc0), .sum(sum), .cout(cout));
    always #5 clk = ~clk;          // 10 ns clock period in simulation

    reg [8*16:1] test_name = "start";

    integer i, j, k, errors_comb, errors_top, n_checked;
    reg [8:0] order [0:511];
    reg [8:0] tmp;
    reg [4:0] expected;
    reg [8:0] prev_vec, prev2_vec;
    reg       prev_valid, prev2_valid;

    // named vectors: {a, b, c0} and a name
    reg [8:0]    nv   [0:9];
    reg [8*16:1] nname[0:9];
    initial begin
        nv[0] = {4'd15, 4'd0,  1'b0}; nname[0] = "F+0+0 =15";
        nv[1] = {4'd15, 4'd0,  1'b1}; nname[1] = "WORST F+0+1 =16";
        nv[2] = {4'd15, 4'd0,  1'b0}; nname[2] = "WORST F+0+0 =15";
        nv[3] = {4'd0,  4'd0,  1'b0}; nname[3] = "0+0+0 =0";
        nv[4] = {4'd15, 4'd15, 1'b1}; nname[4] = "F+F+1 =31";
        nv[5] = {4'd0,  4'd15, 1'b0}; nname[5] = "0+F+0 =15";
        nv[6] = {4'd8,  4'd8,  1'b0}; nname[6] = "8+8+0 =16";
        nv[7] = {4'd6,  4'd3,  1'b1}; nname[7] = "6+3+1 =10";
        nv[8] = {4'd5,  4'd10, 1'b1}; nname[8] = "5+A+1 =16";
        nv[9] = {4'd7,  4'd1,  1'b0}; nname[9] = "7+1+0 =8";
    end

    task check_top;
        begin
            if (prev2_valid) begin
                expected = prev2_vec[8:5] + prev2_vec[4:1] + prev2_vec[0];
                n_checked = n_checked + 1;
                if ({cout, sum} !== expected) begin
                    errors_top = errors_top + 1;
                    $display("TOP ERROR: a=%0d b=%0d c0=%0d -> got %0d, expected %0d",
                             prev2_vec[8:5], prev2_vec[4:1], prev2_vec[0], {cout, sum}, expected);
                end
            end
        end
    endtask

    task apply_top(input [3:0] va, input [3:0] vb, input vc);
        begin
            @(negedge clk);
            check_top;
            ta = va; tb = vb; tc0 = vc;
            prev2_vec = prev_vec; prev2_valid = prev_valid;
            prev_vec = {va, vb, vc}; prev_valid = 1;
        end
    endtask

    initial begin
        errors_comb = 0; errors_top = 0; n_checked = 0; prev_valid = 0; prev2_valid = 0;
        a = 0; b = 0; c0 = 0;

        // ---------- 1) combinational, named vectors (screenshot window 0 - 200 ns)
        $display("[%0d ns] section 1: combinational cla4, named vectors", $time);
        for (i = 0; i < 10; i = i + 1) begin
            {a, b, c0} = nv[i]; test_name = nname[i];
            #10;
            if ({c4, s} !== a + b + c0) begin
                errors_comb = errors_comb + 1;
                $display("COMB ERROR: a=%0d b=%0d c0=%0d -> got %0d, expected %0d", a, b, c0, {c4, s}, a + b + c0);
            end
            #10;
        end

        // ---------- 2) combinational, exhaustive
        $display("[%0d ns] section 2: combinational cla4, all 512 cases", $time);
        test_name = "EXHAUSTIVE 512";
        for (i = 0; i < 512; i = i + 1) begin
            {a, b, c0} = i[8:0];
            #2;
            if ({c4, s} !== a + b + c0) begin
                errors_comb = errors_comb + 1;
                $display("COMB ERROR: a=%0d b=%0d c0=%0d -> got %0d, expected %0d", a, b, c0, {c4, s}, a + b + c0);
            end
        end
        $display("cla4 (combinational): 522 vectors checked, %0d errors", errors_comb);

        // ---------- 3) registered cla4_top
        @(negedge clk); rst_n = 1;
        $display("[%0d ns] section 3: registered cla4_top, named vectors (results 1.5 cycles later)", $time);
        for (i = 0; i < 10; i = i + 1) begin
            test_name = nname[i];
            apply_top(nv[i][8:5], nv[i][4:1], nv[i][0]);
        end

        $display("[%0d ns] section 3b: registered cla4_top, all 512 cases, shuffled", $time);
        for (i = 0; i < 512; i = i + 1) order[i] = i[8:0];
        k = 2025;
        for (i = 511; i > 0; i = i - 1) begin
            k = (k * 1103515245 + 12345) & 32'h7fffffff;
            j = k % (i + 1);
            tmp = order[i]; order[i] = order[j]; order[j] = tmp;
        end
        test_name = "SHUFFLED 512";
        for (i = 0; i < 512; i = i + 1)
            apply_top(order[i][8:5], order[i][4:1], order[i][0]);

        @(negedge clk); check_top;
        prev2_vec = prev_vec; prev2_valid = prev_valid;
        @(negedge clk); check_top;

        $display("cla4_top (registered): %0d vectors checked, %0d errors", n_checked, errors_top);
        if (errors_comb == 0 && errors_top == 0) $display("ALL TESTS PASSED");
        else                                      $display("SOME TESTS FAILED");
        $finish;
    end
endmodule
