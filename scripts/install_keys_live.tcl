proc install_keys_live {} {
    set root {D:/AZFPGA/Az5/project_1}
    if {![string equal -nocase [file normalize [get_property DIRECTORY [current_project]]] $root]} {error "Wrong project"}
    foreach r [get_runs -quiet] {
        if {[regexp -nocase {running|queued|launching|in progress} [get_property STATUS $r]]} {error "Build active: $r"}
    }
    if {[current_design -quiet] ne ""} {close_design}
    foreach n {Key_Debounce.v Key_Click.v View_Control.v} {
        set f [file join $root HDMI_BW_640x480_Vivado2020 $n]
        if {![llength [get_files -quiet $f]]} {add_files -norecurse $f}
    }
    update_compile_order -fileset sources_1
    set bd [get_files */design_1.bd]
    open_bd_design $bd
    if {![llength [get_bd_pins -quiet VGA_Image_640x480_0/keys_n]]} {
        catch {update_module_reference VGA_Image_640x480_0}
    }
    set pin [get_bd_pins -quiet VGA_Image_640x480_0/keys_n]
    if {[llength $pin]!=1} {error "Module reference refresh did not expose keys_n"}
    if {![llength [get_bd_ports -quiet keys_n]]} {
        create_bd_port -dir I -from 3 -to 0 keys_n
        connect_bd_net [get_bd_ports keys_n] $pin
    }
    validate_bd_design
    save_bd_design
    set xdc [file join $root project_1.srcs constrs_1 new keys.xdc]
    if {![llength [get_files -quiet $xdc]]} {add_files -fileset constrs_1 -norecurse $xdc}
    reset_target all $bd
    generate_target all $bd
    make_wrapper -files $bd -top -force
    update_compile_order -fileset sources_1
    set mif [file join $root project_1.srcs sources_1 bd design_1 ip design_1_blk_mem_gen_0_0 design_1_blk_mem_gen_0_0.mif]
    set f [open $mif r]; set a [read $f]; close $f
    set f [open [file join $root HDMI_BW_640x480_Vivado2020 image_bw_640x480.mem] r]; set b [read $f]; close $f
    regsub -all {\s} $a {} a
    regsub -all {\s} $b {} b
    if {[string length $b]!=307200 || $a ne $b} {error "Camera ROM mismatch"}
    reset_run synth_1
    foreach r [get_runs -quiet *_synth_1] {reset_run $r}
    launch_runs impl_1 -to_step write_bitstream -jobs 8
    return "Keys connected, camera ROM verified, build launched in original project"
}
set code [catch {install_keys_live} result opts]
set f [open {D:/AZFPGA/Az5/project_1/keys_install_result.txt} w]
puts $f "code=$code\n$result"
if {$code} {puts $f [dict get $opts -errorinfo]}
close $f
puts $result
