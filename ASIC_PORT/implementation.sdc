# Reserve electrical margin during physical optimization for extracted corners.
source [file join [file dirname [info script]] core.sdc]
set_max_transition 0.40 [current_design]
set_max_fanout 6 [current_design]
