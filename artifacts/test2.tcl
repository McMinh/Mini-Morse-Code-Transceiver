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
targets -set -nocase -filter {name =~ "APU*"}
foreach a {0x10000 0x100000 0x1000000} {
  if {[catch {mwr $a 0x12345678; puts "$a OK: [mrd $a]"} e]} {puts "$a FAIL: $e"}
}