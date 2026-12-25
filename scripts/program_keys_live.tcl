proc ::cos_live::program_keys {} {
    ::cos_live::require_project
    variable root
    set run [get_runs impl_1]
    if {![string match {*write_bitstream Complete*} [get_property STATUS $run]]} {error "Implementation not complete"}
    set bit [file join $root project_1.runs impl_1 design_1_wrapper.bit]
    if {![file exists $bit] || [file size $bit]<1000000} {error "Missing bitstream"}
    set rtl [file join $root HDMI_BW_640x480_Vivado2020 VGA_Image_640x480.v]
    if {[file mtime $bit] < [file mtime $rtl]} {error "Bitstream is older than RTL"}
    if {[current_design -quiet] ne ""} {close_design}
    open_hw_manager
    if {![llength [get_hw_servers -quiet]]} {connect_hw_server -url localhost:3121}
    set target [get_hw_targets -quiet */xilinx_tcf/Digilent/210512180081]
    if {[llength $target]!=1} {error "Expected JTAG target not available"}
    current_hw_target $target
    if {![llength [get_hw_devices -quiet xc7z020_1]]} {open_hw_target}
    set dev [get_hw_devices -quiet xc7z020_1]
    if {[llength $dev]!=1 || [get_property PART $dev] ne "xc7z020"} {error "Unexpected device"}
    current_hw_device $dev
    set_property PROBES.FILE {} $dev
    set_property FULL_PROBES.FILE {} $dev
    set_property PROGRAM.FILE $bit $dev
    program_hw_devices $dev
    refresh_hw_device -update_hw_probes false $dev
    set done [get_property REGISTER.CONFIG_STATUS.BIT14_DONE_PIN $dev]
    set crc [get_property REGISTER.CONFIG_STATUS.BIT00_CRC_ERROR $dev]
    set iderr [get_property REGISTER.CONFIG_STATUS.BIT15_IDCODE_ERROR $dev]
    if {$done ne "1" || $crc ne "0" || $iderr ne "0"} {error "Configuration status DONE=$done CRC=$crc IDCODE=$iderr"}
    return "PROGRAM_VERIFIED DONE=$done CRC=$crc IDCODE=$iderr FILE=$bit"
}
if {![llength [info commands ::cos_live::dispatch_base]]} {
    rename ::cos_live::dispatch ::cos_live::dispatch_base
    proc ::cos_live::dispatch {action} {
        if {$action eq "program_keys"} {return [::cos_live::program_keys]}
        return [::cos_live::dispatch_base $action]
    }
}
puts "COS bridge: program_keys enabled for the original project only"
