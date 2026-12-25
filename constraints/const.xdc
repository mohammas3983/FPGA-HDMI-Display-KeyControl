# Vivado 2020.1 - HDMI lab constraints
# Matches the currently supplied design_1_wrapper port names.
# IMPORTANT: Physical pins below must match the actual ALINX carrier board.
# These assignments come from the lab handout, not a confirmed board model.

# PL 50 MHz clock
set_property PACKAGE_PIN U18 [get_ports {clk_50MHz}]
set_property IOSTANDARD LVCMOS33 [get_ports {clk_50MHz}]
create_clock -name pl_clk -period 20.000 [get_ports {clk_50MHz}]

# HDMI output enable
set_property PACKAGE_PIN V16 [get_ports {oen_0}]
set_property IOSTANDARD LVCMOS33 [get_ports {oen_0}]
set_property DRIVE 12 [get_ports {oen_0}]

# TMDS clock differential pair
set_property PACKAGE_PIN U13 [get_ports {TMDS_Clk_p_0}]
set_property PACKAGE_PIN V13 [get_ports {TMDS_Clk_n_0}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Clk_p_0}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Clk_n_0}]

# TMDS data: constrain P pins; the paired N pins are assigned by OBUFDS placement.
set_property PACKAGE_PIN W14 [get_ports {TMDS_Data_p_0[0]}]
set_property PACKAGE_PIN Y18 [get_ports {TMDS_Data_p_0[1]}]
set_property PACKAGE_PIN Y16 [get_ports {TMDS_Data_p_0[2]}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Data_p_0[0]}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Data_p_0[1]}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Data_p_0[2]}]

# Expected paired N pins for this board pinout:
# Data0_N Y14, Data1_N Y19, Data2_N Y17
