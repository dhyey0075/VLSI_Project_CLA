# Builds both Boolean-board bitstreams (fpga_cla4, fpga_simd8) one after the other and copies
# each .bit and its implementation reports out of the run folder.
# Dhyey Bhalala, 2025102024
#   vivado -mode batch -source scripts/build_bitstreams.tcl
set here [file dirname [file normalize [info script]]]
set root [file normalize [file join $here ..]]
set xpr  [file join $root vivado_project PartIII_adders.xpr]

if {[file exists $xpr]} { open_project $xpr } else { source [file join $here create_project.tcl] }

foreach top {fpga_cla4 fpga_simd8} {
    set_property top $top [current_fileset]
    update_compile_order -fileset sources_1
    reset_run synth_1
    launch_runs impl_1 -to_step write_bitstream -jobs 4
    wait_on_run impl_1
    if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} { error "$top: implementation failed" }

    set rundir [get_property DIRECTORY [get_runs impl_1]]
    file mkdir [file join $root bitstreams] [file join $root reports $top]
    file copy -force [file join $rundir $top.bit] [file join $root bitstreams]
    foreach r [glob -nocomplain [file join $rundir *.rpt]] { file copy -force $r [file join $root reports $top] }
    set srpt [file join [get_property DIRECTORY [get_runs synth_1]] ${top}_utilization_synth.rpt]
    if {[file exists $srpt]} { file copy -force $srpt [file join $root reports $top] }
    puts "$top: bitstream and reports copied"
}
