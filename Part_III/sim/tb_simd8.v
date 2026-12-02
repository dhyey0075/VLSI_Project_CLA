// testbench for the SIMD-reconfigurable 8-bit adder (Part II)
// Dhyey Bhalala, 2025102024 - VLSI Design course project, Part III
//
// section 1 (0 - 400 ns)  : combinational simd_adder8, 20 named vectors (10 inputs, each in mode 0
//                           and mode 1), 20 ns each - this is the screenshot window
// section 2 (~400-~700 ns): registered simd8_top, the same named vectors, results 1.5 cycles later
// section 3               : combinational, EXHAUSTIVE: all 2^17 {a, b, cin} in mode 0 and in mode 1
//                           (262144 vectors)
// section 4               : registered, 5000 random vectors with simd_mode also random, so the mode
//                           changes from one cycle to the next while the pipeline is full
//
// reference model (plain arithmetic, written independently of the CLA equations):
//   mode 0 : {cout, s} = a + b + cin,  cout_lo = carry out of a[3:0] + b[3:0] + cin
//   mode 1 : {cout_lo, s[3:0]} = a[3:0] + b[3:0] + cin,  {cout, s[7:4]} = a[7:4] + b[7:4]
// test_name holds the name of the current vector: show it in the waveform with radix ASCII.
`timescale 1ns/1ps
module tb_simd8;
    // ---------------- combinational DUT
    reg  [7:0] a = 0, b = 0;
    reg        cin = 0, simd_mode = 0;
    wire [7:0] s;
    wire       cout_lo, cout;
    simd_adder8 dut_comb (.a(a), .b(b), .cin(cin), .simd_mode(simd_mode),
                          .s(s), .cout_lo(cout_lo), .cout(cout));

    // ---------------- registered DUT
    reg        clk = 0;
    reg        rst_n = 0;
    reg  [7:0] ta = 0, tb = 0;
    reg        tcin = 0, tmode = 0;
    wire [7:0] tsum;
    wire       tcout_lo, tcout;
    simd8_top dut_top (.clk(clk), .rst_n(rst_n), .a(ta), .b(tb), .cin(tcin), .simd_mode(tmode),
                       .sum(tsum), .cout_lo(tcout_lo), .cout(tcout));
    always #5 clk = ~clk;          // 10 ns clock period in simulation

    reg [8*20:1] test_name = "start";

    // ---------------- reference model: returns {cout, cout_lo, s[7:0]}
    function [9:0] model(input [7:0] fa, input [7:0] fb, input fcin, input fmode);
        reg [4:0] lo, hi;
        reg [8:0] full;
        begin
            lo   = fa[3:0] + fb[3:0] + fcin;
            full = fa + fb + fcin;
            hi   = fa[7:4] + fb[7:4];                  // mode 1: high half has no carry-in
            if (fmode == 1'b0) model = {full[8], lo[4], full[7:0]};
            else               model = {hi[4],   lo[4], hi[3:0], lo[3:0]};
        end
    endfunction

    integer i, n, seed, errors_comb, errors_top, n_comb, n_top;
    reg [9:0] exp_v;
    reg [17:0] prev_vec, prev2_vec;              // {a, b, cin, mode}
    reg        prev_valid, prev2_valid;
    reg [17:0] rv;

    // named vectors {a, b, cin} and names; each is run in mode 0 and then in mode 1
    reg [16:0]   nv   [0:9];
    reg [8*14:1] nname[0:9];
    initial begin
        nv[0] = {8'hFF, 8'h00, 1'b0}; nname[0] = "FF+00+0";
        nv[1] = {8'hFF, 8'h00, 1'b1}; nname[1] = "WORST FF+00+1";   // handout worst case: cin ripples to S7
        nv[2] = {8'h0F, 8'h01, 1'b0}; nname[2] = "0F+01+0";         // carry out of the low half only
        nv[3] = {8'hFF, 8'hFF, 1'b1}; nname[3] = "FF+FF+1";
        nv[4] = {8'h37, 8'h48, 1'b0}; nname[4] = "37+48+0";         // no carries at all, same in both modes
        nv[5] = {8'h9A, 8'h76, 1'b1}; nname[5] = "9A+76+1";
        nv[6] = {8'h80, 8'h80, 1'b0}; nname[6] = "80+80+0";         // carry only out of the top bit
        nv[7] = {8'h08, 8'h08, 1'b0}; nname[7] = "08+08+0";         // generate at bit 3 -> into the high half
        nv[8] = {8'h00, 8'h00, 1'b0}; nname[8] = "00+00+0";
        nv[9] = {8'h7F, 8'h01, 1'b0}; nname[9] = "7F+01+0";
    end

    task check_comb;
        begin
            exp_v  = model(a, b, cin, simd_mode);
            n_comb = n_comb + 1;
            if ({cout, cout_lo, s} !== exp_v) begin
                errors_comb = errors_comb + 1;
                if (errors_comb < 20)
                    $display("COMB ERROR: mode=%0d a=%h b=%h cin=%0d -> got cout=%0d cout_lo=%0d s=%h, expected cout=%0d cout_lo=%0d s=%h",
                             simd_mode, a, b, cin, cout, cout_lo, s, exp_v[9], exp_v[8], exp_v[7:0]);
            end
        end
    endtask

    task check_top;
        begin
            if (prev2_valid) begin
                exp_v = model(prev2_vec[17:10], prev2_vec[9:2], prev2_vec[1], prev2_vec[0]);
                n_top = n_top + 1;
                if ({tcout, tcout_lo, tsum} !== exp_v) begin
                    errors_top = errors_top + 1;
                    if (errors_top < 20)
                        $display("TOP ERROR: mode=%0d a=%h b=%h cin=%0d -> got cout=%0d cout_lo=%0d s=%h, expected cout=%0d cout_lo=%0d s=%h",
                                 prev2_vec[0], prev2_vec[17:10], prev2_vec[9:2], prev2_vec[1],
                                 tcout, tcout_lo, tsum, exp_v[9], exp_v[8], exp_v[7:0]);
                end
            end
        end
    endtask

    task apply_top(input [7:0] va, input [7:0] vb, input vc, input vm);
        begin
            @(negedge clk);
            check_top;
            ta = va; tb = vb; tcin = vc; tmode = vm;
            prev2_vec = prev_vec; prev2_valid = prev_valid;
            prev_vec = {va, vb, vc, vm}; prev_valid = 1;
        end
    endtask

    initial begin
        errors_comb = 0; errors_top = 0; n_comb = 0; n_top = 0;
        prev_valid = 0; prev2_valid = 0;

        // ---------- 1) combinational, named vectors, mode 0 then mode 1 (screenshot window)
        $display("[%0d ns] section 1: combinational simd_adder8, named vectors", $time);
        for (i = 0; i < 10; i = i + 1) begin
            {a, b, cin} = nv[i];
            simd_mode = 0; test_name = {nname[i], " m0"};
            #10 check_comb; #10;
            simd_mode = 1; test_name = {nname[i], " m1"};
            #10 check_comb; #10;
        end

        // ---------- 2) registered, named vectors
        @(negedge clk); rst_n = 1;
        $display("[%0d ns] section 2: registered simd8_top, named vectors (results 1.5 cycles later)", $time);
        for (i = 0; i < 10; i = i + 1) begin
            test_name = {nname[i], " m0"};
            apply_top(nv[i][16:9], nv[i][8:1], nv[i][0], 1'b0);
            test_name = {nname[i], " m1"};
            apply_top(nv[i][16:9], nv[i][8:1], nv[i][0], 1'b1);
        end
        // flush the pipeline so the last two named vectors are checked here too
        test_name = "flush";
        apply_top(8'h00, 8'h00, 1'b0, 1'b0);
        apply_top(8'h00, 8'h00, 1'b0, 1'b0);

        // ---------- 3) combinational, exhaustive in both modes
        $display("[%0d ns] section 3: combinational simd_adder8, all 2^17 inputs x 2 modes", $time);
        test_name = "EXHAUSTIVE";
        for (n = 0; n < 2; n = n + 1) begin
            simd_mode = n[0];
            for (i = 0; i < 131072; i = i + 1) begin
                {a, b, cin} = i[16:0];
                #1 check_comb;
            end
        end
        $display("simd_adder8 (combinational): %0d vectors checked, %0d errors", n_comb, errors_comb);

        // ---------- 4) registered, random vectors with random mode
        $display("[%0d ns] section 4: registered simd8_top, 5000 random vectors, mode random", $time);
        test_name = "RANDOM 5000";
        seed = 2025102024;
        for (i = 0; i < 5000; i = i + 1) begin
            rv = $random(seed);
            apply_top(rv[17:10], rv[9:2], rv[1], rv[0]);
        end
        test_name = "flush";
        apply_top(8'h00, 8'h00, 1'b0, 1'b0);
        apply_top(8'h00, 8'h00, 1'b0, 1'b0);
        @(negedge clk); check_top;

        $display("simd8_top (registered): %0d vectors checked, %0d errors", n_top, errors_top);
        if (errors_comb == 0 && errors_top == 0) $display("ALL TESTS PASSED");
        else                                      $display("SOME TESTS FAILED");
        $finish;
    end
endmodule
