# Read-only status bridge for an already open Vivado GUI.
namespace eval ::cos_monitor {
    variable folder [file dirname [file normalize [info script]]]
    variable timer ""
    variable active 0
}
proc ::cos_monitor::snapshot {} {
    variable folder
    set lines [list "time=[clock format [clock seconds] -format {%Y-%m-%d %H:%M:%S}]" "pid=[pid]" "vivado=[version -short]"]
    if {![catch {current_project -quiet} project] && $project ne ""} {
        lappend lines "project=$project"
        catch {lappend lines "part=[get_property PART $project]"}
        catch {lappend lines "project_directory=[get_property DIRECTORY $project]"}
        foreach run [get_runs -quiet] {
            if {![catch {get_property STATUS $run} status]} {
                lappend lines "run=$run status=$status progress=[get_property PROGRESS $run]"
            }
        }
        if {![catch {current_bd_design -quiet} bd] && $bd ne ""} {
            lappend lines "block_design=$bd"
            catch {lappend lines "blocks=[get_bd_cells -quiet]"}
        }
    } else {
        lappend lines "project=none"
    }
    set path [file join $folder vivado_monitor_status.txt]
    set f [open ${path}.tmp w]
    puts $f [join $lines "\n"]
    close $f
    file rename -force ${path}.tmp $path
}
proc ::cos_monitor::tick {} {
    variable timer
    variable active
    if {!$active} {return}
    if {[catch {::cos_monitor::snapshot} error]} {
        puts "Vivado monitor: $error"
    }
    set timer [after 3000 ::cos_monitor::tick]
}
proc ::cos_monitor::stop {} {
    variable timer
    variable active
    set active 0
    if {$timer ne ""} {after cancel $timer; set timer ""}
    puts "Vivado read-only monitor stopped"
}
proc ::cos_monitor::start {} {
    variable active
    ::cos_monitor::stop
    set active 1
    ::cos_monitor::tick
    puts "Vivado read-only monitor active"
}
::cos_monitor::start
