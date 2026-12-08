set d [file normalize [file dirname [info script]]]
connect
after 1000
targets -set -nocase -filter {name =~ "arm*#0"}
rst -system
after 3000
targets -set -nocase -filter {name =~ "arm*#0"}
source $d/ps7_init.tcl
ps7_init
targets -set -nocase -filter {name =~ "xc7z*"}
fpga -file $d/morse_top.bit
puts "FPGA: [fpga -state]"
targets -set -nocase -filter {name =~ "arm*#0"}
ps7_post_config
stop
after 500
set f $d/uart_bridge.bin
set n [expr {([file size $f] + 3) / 4}]
targets -set -nocase -filter {name =~ "APU*"}
mwr -bin -file $f 0x0 $n
puts "LOADED: [mrd 0x0 4]"
targets -set -nocase -filter {name =~ "arm*#0"}
rwr pc 0x0
con
puts "BRIDGE RUNNING"
