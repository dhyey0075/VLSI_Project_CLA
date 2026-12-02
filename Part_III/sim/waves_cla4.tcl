# waveform setup for tb_cla4 (Part I). In the Vivado Tcl console after the simulation opens:
#   source <path>/waves_cla4.tcl
create_wave_config "Dhyey-Bhalala-2025102024-PartIII-cla4"
add_wave_divider "Dhyey-Bhalala-2025102024  cla4 (combinational)"
add_wave -radix ascii    /tb_cla4/test_name
add_wave -radix unsigned /tb_cla4/a
add_wave -radix unsigned /tb_cla4/b
add_wave -radix bin      /tb_cla4/c0
add_wave -radix bin      /tb_cla4/s
add_wave -radix bin      /tb_cla4/c4
add_wave_divider "cla4_top (registered)"
add_wave -radix bin      /tb_cla4/clk
add_wave -radix bin      /tb_cla4/rst_n
add_wave -radix unsigned /tb_cla4/ta
add_wave -radix unsigned /tb_cla4/tb
add_wave -radix bin      /tb_cla4/tc0
add_wave -radix bin      /tb_cla4/sum
add_wave -radix bin      /tb_cla4/cout
add_wave -radix dec      /tb_cla4/errors_comb
add_wave -radix dec      /tb_cla4/errors_top
restart
run all
