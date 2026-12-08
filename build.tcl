set origin_dir [file normalize [file dirname [info script]]]

create_project morse $origin_dir/vivado -part xc7z020clg400-1 -force
catch { set_property board_part digilentinc.com:arty-z7-20:part0:1.1 [current_project] }

# NEORV32: library neorv32, VHDL-2008
set core   $origin_dir/neorv32/rtl/core
set nfiles [glob $core/*.vhd]
foreach f [glob -nocomplain $core/mem/*default.vhd] { lappend nfiles $f }
add_files -norecurse $nfiles
set_property library   neorv32     [get_files $nfiles]
set_property file_type {VHDL 2008} [get_files $nfiles]

# Block design (PS) + wrapper + top + constraints
source $origin_dir/bd/design_1.tcl
generate_target all [get_files design_1.bd]
add_files -norecurse $origin_dir/rtl/design_1_wrapper.v
add_files -norecurse $origin_dir/rtl/morse_top.vhd
add_files -fileset constrs_1 -norecurse $origin_dir/constraints/morse.xdc
set_property top morse_top [current_fileset]
update_compile_order -fileset sources_1

# Build
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} { error "Build failed" }

set art $origin_dir/artifacts
file mkdir $art
file copy -force $origin_dir/vivado/morse.runs/impl_1/morse_top.bit $art/morse_top.bit
write_hw_platform -fixed -include_bit -force $art/morse_top.xsa
catch { exec tar -xf $art/morse_top.xsa -C $art ps7_init.tcl }