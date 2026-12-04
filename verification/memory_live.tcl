set out [file normalize [lindex $argv 0]]
set mode [lindex $argv 1]
file mkdir $out
set run [file normalize [lindex $argv 2]]
set probes [file join $run fpga_top.ltx]
if {![file isfile $probes]} {error "Missing generated probe map $probes"}

open_hw_manager
connect_hw_server
set targets [get_hw_targets -quiet]
if {[llength $targets] != 1} {error "Expected one JTAG target. Found: $targets"}
set target [lindex $targets 0]
set_property PARAM.FREQUENCY 1000000 $target
open_hw_target $target
set devices [get_hw_devices -quiet xc7a100t_*]
if {[llength $devices] != 1} {error "Expected one XC7A100T. Found: [get_hw_devices]"}
set dev [lindex $devices 0]
current_hw_device $dev
set_property BSCAN_SWITCH_USER_MASK 1111 $dev
set_property PROBES.FILE $probes $dev
set_property FULL_PROBES.FILE $probes $dev
refresh_hw_device $dev
puts "Device status: [get_property -quiet REGISTER.CONFIG_STATUS $dev]; USR_ACCESS: [get_property -quiet REGISTER.USR_ACCESS $dev]"
set ila [get_hw_ilas -quiet -of_objects $dev -filter {CELL_NAME == panel_ila}]
if {[llength $ila] != 1} {error "Expected programmed memory ILA. Found: [get_hw_ilas -of_objects $dev]"}

set probe [get_hw_probes -quiet panel_trace -of_objects $ila]
if {[llength $probe] != 1 || [get_property PROBE_PORT_BIT_COUNT $probe] != 24} {
    error "Expected one memory panel_trace probe with 24 bits."
}
set_property DISPLAY_RADIX HEX $probe

proc select_trigger {probe bit} {
    set compare [string repeat X 24]
    set index [expr {23 - $bit}]
    set compare [string replace $compare $index $index 1]
    set_property TRIGGER_COMPARE_VALUE "eq24'b$compare" $probe
}

proc save_capture {ila out stem} {
    wait_on_hw_ila $ila
    set data [upload_hw_ila_data $ila]
    write_hw_ila_data -csv_file [file join $out $stem.csv] $data
    write_hw_ila_data [file join $out $stem.ila] $data
    puts "Saved $stem"
    flush stdout
}

reset_hw_ila $ila
set_property CONTROL.DATA_DEPTH 1024 $ila
set_property CONTROL.TRIGGER_POSITION 128 $ila

if {$mode eq "smoke"} {
    select_trigger $probe 5
    run_hw_ila -trigger_now $ila
    save_capture $ila $out smoke
    close_hw_manager
    return
}

foreach trial {1 2} {
    select_trigger $probe 4
    run_hw_ila $ila
    puts "RUN $trial RESET: press and release BTN1."
    flush stdout
    save_capture $ila $out run${trial}_reset
    for {set value 0} {$value < 16} {incr value} {
        set nibble [format %04b $value]
        set_property TRIGGER_COMPARE_VALUE "eq24'b[string repeat X 20]$nibble" $probe
        run_hw_ila $ila
        puts "RUN $trial: set SW3 SW2 SW1 SW0 to $nibble. Wait for PRESS."
        flush stdout
        wait_on_hw_ila $ila
        select_trigger $probe 5
        run_hw_ila $ila
        puts "PRESS BTN0 once and release. Keep switches at $nibble."
        flush stdout
        save_capture $ila $out run${trial}_sw$nibble
    }
}
close_hw_manager
