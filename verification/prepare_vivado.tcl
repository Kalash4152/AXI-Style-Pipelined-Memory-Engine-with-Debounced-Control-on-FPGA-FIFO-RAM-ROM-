# Prepare the Arty A7-100T project from this checkout.
proc prepare_panel {name here} {
    set root [file dirname $here]
    set part xc7a100tcsg324-1
    set dir [file join $here projects $name]
    set xpr [file join $dir ${name}.xpr]
    if {[llength [get_projects -quiet]]} {
        if {[file normalize [get_property DIRECTORY [current_project]]] ne $dir ||
            [get_property NAME [current_project]] ne $name} {
            error "Close the current project before opening $xpr."
        }
    } elseif {[file exists $xpr]} {
        open_project $xpr
    } else {
        create_project $name $dir -part $part
    }

    set design {rtldesign.v fpgaTOP.v}
    set xdc contraint.xdc
    set tests {testbench.v}
    set synth_top fpga_top
    set sim_top tb_pipeline
    if {[get_property PART [current_project]] ne $part} {error "Expected $part."}
    foreach {fileset paths} [list sources_1 $design constrs_1 $xdc sim_1 $tests] {
        foreach path $paths {
            set full [file join $root $path]
            if {![llength [get_files -quiet -of_objects [get_filesets $fileset] $full]]} {
                add_files -norecurse -fileset $fileset $full
            }
        }
    }
    foreach test $tests {
        set_property file_type SystemVerilog [get_files [file join $root $test]]
    }
    set_property top $synth_top [get_filesets sources_1]
    set_property top_auto_set false [get_filesets sim_1]
    set_property top $sim_top [get_filesets sim_1]
    set_property xsim.simulate.runtime all [get_filesets sim_1]
    set_property -dict [list xsim.elaborate.xelab.more_options {--timescale 1ns/1ps}] [get_filesets sim_1]
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1

    set run [get_runs impl_1]
    set hook [file join $here panel_ila.tcl]
    set routed [file join [get_property DIRECTORY $run] ${synth_top}_routed.dcp]
    set existing_map [file join [get_property DIRECTORY $run] programming_readiness ${name}.ltx]
    # A GUI handoff can reuse the batch-verified implementation if it is current.
    if {[get_property STATUS $run] eq "route_design Complete!" &&
        [get_property NEEDS_REFRESH $run] in {0 false FALSE} &&
        [get_property STEPS.OPT_DESIGN.TCL.PRE $run] eq $hook &&
        [file exists $routed] && [file exists $existing_map]} {
        set changed [expr {[file mtime $hook] > [file mtime $routed]}]
        foreach path [concat $design $xdc] {
            if {[file mtime [file join $root $path]] > [file mtime $routed]} {set changed 1}
        }
        if {!$changed} {
            check_panel_route $name $dir
            return
        }
    }
    set_property STEPS.OPT_DESIGN.TCL.PRE $hook $run
    if {[llength [current_design -quiet]]} {close_design}
    reset_run impl_1
    reset_run synth_1
    launch_runs impl_1 -to_step route_design -jobs 2
    # Batch waits here. The GUI uses the status poll below.
    wait_on_run impl_1
    check_panel_route $name $dir
}

proc check_panel_route {name dir} {
    if {![llength [get_projects -quiet]] ||
        [file normalize [get_property DIRECTORY [current_project]]] ne $dir} {
        error "The $name project was closed before the readiness check."
    }
    set run [get_runs impl_1]
    set status [get_property STATUS $run]
    if {$status ne "route_design Complete!"} {
        if {[regexp -nocase {error|fail|cancel} $status]} {error "Implementation failed: $status"}
        after 2000 [list check_panel_route $name $dir]
        return
    }

    if {[llength [current_design -quiet]]} {close_design}
    open_run impl_1
    if {![llength [get_debug_cores -quiet panel_ila]]} {error "Panel capture core is missing."}
    set reports [file join [get_property DIRECTORY $run] programming_readiness]
    file mkdir $reports
    report_timing_summary -report_unconstrained -file [file join $reports timing.rpt]
    report_route_status -file [file join $reports route.rpt]
    report_bus_skew -file [file join $reports bus_skew.rpt]
    report_drc -file [file join $reports drc.rpt]
    set violations [get_drc_violations -quiet -filter {SEVERITY == "Error" || SEVERITY == "Critical Warning"}]
    if {[llength $violations]} {error "Clear DRC violations before generating a bitstream: $violations"}
    foreach mode {setup hold} {
        set paths [get_timing_paths -$mode -max_paths 1]
        if {![llength $paths] || [get_property SLACK $paths] < 0} {
            error "No passing $mode timing result. See $reports."
        }
    }
    write_debug_probes -force [file join $reports ${name}.ltx]
    puts "$name implementation passes setup, hold and DRC. Reports: $reports"
    puts "Use Generate Bitstream in the Vivado Flow Navigator."
}

prepare_panel memory [file dirname [file normalize [info script]]]
