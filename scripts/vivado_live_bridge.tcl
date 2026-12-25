# Local, allowlisted command bridge for the open Vivado project.
# No arbitrary Tcl evaluation or network listener.
if {[llength [info commands ::cos_monitor::stop]]} {::cos_monitor::stop}
if {[llength [info commands ::cos_live::stop]]} {::cos_live::stop}
namespace eval ::cos_live {
    variable root [file dirname [file normalize [info script]]]
    variable timer ""
    variable active 1
    variable busy 0
}
proc ::cos_live::write_result {name data} {
    variable root
    set path [file join $root $name]
    set f [open ${path}.tmp w]
    puts $f $data
    close $f
    file rename -force ${path}.tmp $path
}
proc ::cos_live::status {} {
    variable busy
    set out [list "time_epoch=[clock seconds]" "pid=[pid]" "bridge=live_allowlisted" "busy=$busy"]
    if {![catch {current_project -quiet} p] && $p ne ""} {
        lappend out "project=$p" "project_directory=[get_property DIRECTORY $p]"
        foreach r [get_runs -quiet] {
            lappend out "run=$r status=[get_property STATUS $r] progress=[get_property PROGRESS $r]"
        }
    }
    if {![catch {get_hw_devices -quiet xc7z020_1} dev] && [llength $dev] == 1} {
        foreach p {PROGRAM.FILE REGISTER.CONFIG_STATUS.BIT14_DONE_PIN REGISTER.CONFIG_STATUS.BIT00_CRC_ERROR} {
            catch {lappend out "hw_$p=[get_property $p $dev]"}
        }
    }
    ::cos_live::write_result vivado_live_status.txt [join $out \n]
}
proc ::cos_live::require_project {} {
    variable root
    set p [current_project -quiet]
    if {$p eq "" || ![string equal -nocase [file normalize [get_property DIRECTORY $p]] $root]} {error "Wrong project: open the original project_1.xpr"}
}
proc ::cos_live::sync_rom_build {} {
    variable root
    ::cos_live::require_project
    foreach r [get_runs -quiet] {
        if {[regexp -nocase {running|queued|launching|in progress} [get_property STATUS $r]]} {error "A build is already active"}
    }
    set bd [get_files */design_1.bd]
    if {[llength $bd] != 1} {error "Expected one design_1.bd"}
    open_bd_design $bd
    set coe [file join $root HDMI_BW_640x480_Vivado2020 image_bw_640x480.coe]
    set_property -dict [list CONFIG.Load_Init_File true CONFIG.Coe_File $coe] [get_bd_cells blk_mem_gen_0]
    validate_bd_design
    save_bd_design
    reset_target all $bd
    generate_target all $bd
    set mif [file join $root project_1.srcs sources_1 bd design_1 ip design_1_blk_mem_gen_0_0 design_1_blk_mem_gen_0_0.mif]
    set f [open $mif r]; set a [read $f]; close $f
    set f [open [file join $root HDMI_BW_640x480_Vivado2020 image_bw_640x480.mem] r]; set b [read $f]; close $f
    regsub -all {\s} $a {} a
    regsub -all {\s} $b {} b
    if {[string length $b] != 307200 || $a ne $b} {error "ROM MIF verification failed"}
    reset_run synth_1
    foreach r [get_runs -quiet *_synth_1] {reset_run $r}
    launch_runs impl_1 -to_step write_bitstream -jobs 8
    return "ROM verified (307200 bits); original GUI project build launched"
}
proc ::cos_live::dispatch {action} {
    switch -exact -- $action {
        ping {return "pong [pid] [version -short]"}
        status {::cos_live::status; return "status refreshed"}
        sync_rom_build {return [::cos_live::sync_rom_build]}
        default {error "Unsupported action"}
    }
}
proc ::cos_live::tick {} {
    variable root
    variable active
    variable busy
    variable timer
    if {!$active} {return}
    if {!$busy} {
        catch {::cos_live::status}
        set req [file join $root vivado_live_request.txt]
        if {[file exists $req]} {
            set busy 1
            if {![catch {file rename $req ${req}.processing}]} {
                set f [open ${req}.processing r]; set data [string trim [read $f]]; close $f
                if {[regexp {^([A-Za-z0-9_-]{1,64}) ([a-z_]+)$} $data -> id action]} {
                    puts "COS live request: $action"
                    set rc [catch {::cos_live::dispatch $action} result]
                    catch {::cos_live::write_result vivado_live_response.txt "id=$id\naction=$action\ncode=$rc\n$result"}
                }
                file delete ${req}.processing
            }
            set busy 0
        }
    }
    if {$active} {set timer [after 3000 ::cos_live::tick]}
}
proc ::cos_live::stop {} {
    variable active
    variable timer
    set active 0
    if {$timer ne ""} {after cancel $timer; set timer ""}
    puts "COS live bridge stopped"
}
::cos_live::tick
puts "COS live bridge ready (local allowlisted actions)"
