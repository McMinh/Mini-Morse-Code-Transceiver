connect
after 1000
targets -set -nocase -filter {name =~ "arm*#0"}
rst -system
after 3000
targets -set -nocase -filter {name =~ "xc7z*"}
fpga -file morse_top.bit
targets -set -nocase -filter {name =~ "arm*#0"}
source ps7_init.tcl
ps7_init
ps7_post_config
puts "--- OCM ---"
mwr 0x10000 0x12345678
mrd 0x10000
puts "--- DDR ---"
mwr 0x100000 0x12345678
mrd 0x100000