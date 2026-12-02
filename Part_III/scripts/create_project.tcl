# Recreates the Vivado 2023.2 project for Part III from the files in this folder.
# Dhyey Bhalala, 2025102024
#   GUI : Tools -> Run Tcl Script... -> scripts/create_project.tcl
#   CLI : vivado -mode batch -source scripts/create_project.tcl
# The project is created in ./vivado_project (keep the path free of spaces).
set here [file dirname [file normalize [info script]]]
set root [file normalize [file join $here ..]]

create_project PartIII_adders [file join $root vivado_project] -part xc7s50csga324-1 -force

# design sources: the adders (rtl/) and the Boolean-board wrappers (fpga/)
add_files -norecurse [concat [glob [file join $root rtl *.v]] [glob [file join $root fpga *.v]]]
# one constraint file for both board tops (same port names)
add_files -fileset constrs_1 -norecurse [file join $root fpga boolean.xdc]
# simulation sources: the two self-checking testbenches
add_files -fileset sim_1 -norecurse [glob [file join $root sim *.v]]

set_property top fpga_cla4 [current_fileset]
set_property top tb_cla4   [get_filesets sim_1]
# the testbenches run past 1000 ns, so let every simulation run to $finish
set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "Project created: [file join $root vivado_project PartIII_adders.xpr]"
