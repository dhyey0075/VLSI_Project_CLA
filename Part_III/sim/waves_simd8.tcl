# waveform setup for tb_simd8 (Part II). In the Vivado Tcl console after the simulation opens:
#   source <path>/waves_simd8.tcl
create_wave_config "Dhyey-Bhalala-2025102024-PartIII-simd8"
add_wave_divider "Dhyey-Bhalala-2025102024  simd_adder8 (combinational)"
add_wave -radix ascii /tb_simd8/test_name
add_wave -radix bin   /tb_simd8/simd_mode
add_wave -radix hex   /tb_simd8/a
add_wave -radix hex   /tb_simd8/b
add_wave -radix bin   /tb_simd8/cin
add_wave -radix bin   /tb_simd8/cout_lo
add_wave -radix bin   /tb_simd8/dut_comb/cin1
add_wave -radix hex   /tb_simd8/s
add_wave -radix bin   /tb_simd8/cout
add_wave_divider "simd8_top (registered)"
add_wave -radix bin   /tb_simd8/clk
add_wave -radix bin   /tb_simd8/rst_n
add_wave -radix bin   /tb_simd8/tmode
add_wave -radix hex   /tb_simd8/ta
add_wave -radix hex   /tb_simd8/tb
add_wave -radix bin   /tb_simd8/tcin
add_wave -radix hex   /tb_simd8/tsum
add_wave -radix bin   /tb_simd8/tcout_lo
add_wave -radix bin   /tb_simd8/tcout
add_wave -radix dec   /tb_simd8/errors_comb
add_wave -radix dec   /tb_simd8/errors_top
restart
run all
