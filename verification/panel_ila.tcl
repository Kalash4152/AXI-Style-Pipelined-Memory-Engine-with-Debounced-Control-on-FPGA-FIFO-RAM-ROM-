# Vivado implementation hook. Preserve bit order in the JTAG capture bus.
create_debug_core panel_ila ila
set_property C_DATA_DEPTH 1024 [get_debug_cores panel_ila]
set clock_net [get_nets -of_objects [get_pins -of_objects [get_cells -hier -filter {REF_NAME == BUFG}] -filter {DIRECTION == OUT}]]
if {[llength $clock_net] != 1} {error "Expected one buffered panel clock, got $clock_net"}
connect_debug_port panel_ila/clk $clock_net

set by_name [dict create]
foreach net [get_nets -quiet -filter {NAME =~ panel_trace*}] {
    set name [get_property NAME $net]
    if {[regexp {^panel_trace\[[0-9]+\]$} $name]} {dict set by_name $name $net}
}
set width [dict size $by_name]
if {$width ni {24 57}} {error "Unexpected panel trace width $width: [dict keys $by_name]"}
set nets {}
for {set bit 0} {$bit < $width} {incr bit} {
    set name [format {panel_trace[%d]} $bit]
    if {![dict exists $by_name $name]} {error "Missing ILA signal $name"}
    lappend nets [dict get $by_name $name]
}
set port [get_debug_ports panel_ila/probe0]
set_property port_width $width $port
connect_debug_port panel_ila/probe0 $nets
