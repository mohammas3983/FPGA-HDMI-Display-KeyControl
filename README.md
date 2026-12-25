<div align="center">
  <img src="docs/banner.svg" alt="Zynq-7020 HDMI 640×480 Display & Interactive Key Control" width="100%" />

  <br/><br/>

  <a href="https://github.com/mohammas3983/FPGA-HDMI-Display-KeyControl"><img alt="Repo" src="https://img.shields.io/badge/Repository-FPGA--HDMI--Display--KeyControl-0ea5e9?style=for-the-badge" /></a>
  <a href="#complete-file-by-file-inventory"><img alt="Files" src="https://img.shields.io/badge/Tracked%20Files-33-34d399?style=for-the-badge" /></a>
  <a href="#exhaustive-module--interface-reference"><img alt="HDL" src="https://img.shields.io/badge/HDL%20Sources-7-a78bfa?style=for-the-badge" /></a>
  <a href="#constraints--xdc-reference"><img alt="Constraints" src="https://img.shields.io/badge/XDC%20Files-2-f59e0b?style=for-the-badge" /></a>
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/License-MIT-6366f1?style=for-the-badge" /></a>

  <p><strong>English</strong> | <a href="README.fa.md">نسخه فارسی (مستندات کامل)</a></p>
  <p>📚 <strong>Deep-Dive Manuals:</strong> <a href="docs/RTL_DEEP_DIVE.md">RTL Deep Dive (`docs/RTL_DEEP_DIVE.md`)</a> • <a href="docs/VERIFICATION_AND_REPORTS.md">14-Test Matrix & Bank-34 Pinout (`docs/VERIFICATION_AND_REPORTS.md`)</a></p>
</div>

---

## Table of Contents

1. [Executive Engineering Summary](#executive-engineering-summary)
2. [Visual Gallery & Architecture Diagrams](#visual-gallery--architecture-diagrams)
3. [Repository Metrics & Composition](#repository-metrics--composition)
4. [Exhaustive Module & Interface Reference](#exhaustive-module--interface-reference)
5. [Constraints & XDC Reference](#constraints--xdc-reference)
6. [Memory / Filter Coefficient Analysis (`.coe` / `.mem`)](#memory--filter-coefficient-analysis-coe--mem)
7. [Scripts, Automation & Reports](#scripts-automation--reports)
8. [Complete File-by-File Inventory (with SHA-256)](#complete-file-by-file-inventory-with-sha-256)
9. [Simulation, Synthesis & Hardware Bring-Up Playbook](#simulation-synthesis--hardware-bring-up-playbook)
10. [Engineering Best Practices & Verification Checklist](#engineering-best-practices--verification-checklist)
11. [Troubleshooting Guide](#troubleshooting-guide)
12. [Author & License](#author--license)

---

## Executive Engineering Summary

Hardware-verified 640×480 @ 60 Hz HDMI video display pipeline targeting Xilinx Zynq-7020 (`xc7z020clg400-2`) on ALINX AX7Z020. Combines a 37.5 KiB 1-bit BRAM image ROM, streaming hardware XOR edge detection, 2-FF metastability-hardened debouncing (`~20 ms`), single/double-click detection (`~300 ms`), centered `1×/2×/4×` zoom & clamped panning, Python Floyd-Steinberg `.coe/.mem` builders, and Vivado TCL automation.

Every module table, port width, constraint line, memory statistic, and SHA-256 digest in this README was **automatically extracted directly from the checked-in source files** so that documentation always matches the actual hardware implementation 1:1.

---

## Visual Gallery & Architecture Diagrams

### System Block Architecture

<div align="center">
  <img src="docs/architecture.svg" alt="Architecture Diagram" width="100%" />
</div>

### Captured Outputs & Reference Images

| Artifact | Preview |
| --- | :---: |
| `assets/camera_expected_edges.png`<br/>(6.2 KB) | ![camera_expected_edges](assets/camera_expected_edges.png) |
| `assets/debug_expected_edges.png`<br/>(2.4 KB) | ![debug_expected_edges](assets/debug_expected_edges.png) |
| `assets/image_bw_640x480.png`<br/>(5.2 KB) | ![image_bw_640x480](assets/image_bw_640x480.png) |
| `reports/hardware_output_screenshot.png`<br/>(5.2 KB) | ![hardware_output_screenshot](reports/hardware_output_screenshot.png) |

---

## Repository Metrics & Composition

| Category | Count | Notes |
| --- | :---: | --- |
| **Total Tracked Source/Doc Files** | `33` | Excludes `.git/`, `.runs/`, `.cache/`, `.sim/`, `.Xil/`, `ipshared/` |
| **Verilog / SystemVerilog Files** | `7` | `.v` / `.sv` RTL & testbench sources |
| **VHDL Files** | `0` | `.vhd` / `.vhdl` reference/IP sources |
| **XDC Constraint Files** | `2` | Clock, pinout, and I/O standard rules |
| **Memory / Coefficient Files** | `2` | `.coe` / `.mem` initialization vectors |
| **Python / TCL / MATLAB Scripts** | `7` | Asset builders, Vivado automation & prototypes |
| **PDF Reports** | `0` | Official lab & project documentation |
| **Total Code Lines (HDL + Scripts)** | `783` | Non-binary text lines |
| **Total Clean Repository Size** | `1730.8 KB` | Fast clone & GitHub browsing |

---

## Exhaustive Module & Interface Reference

### 1. Module `Key_Click` — [`rtl/Key_Click.v`](rtl/Key_Click.v)
- **Source Lines:** `30` | **SHA-256:** `63cc98d0`

| Direction | Type | Width | Signal(s) |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk, rst, press` |
| `output` | `reg` | `1-bit` | `single_click, double_click` |

<details><summary>View Source Header Excerpt</summary>

```verilog
module Key_Click #(parameter N=7553571)(
    input wire clk, rst, press,
    output reg single_click, double_click
);
    reg waiting;
    reg [(N>1?$clog2(N):1)-1:0] counter;
    always @(posedge clk) begin
        if (rst) begin
            waiting<=0; counter<=0; single_click<=0; double_click<=0;
        end else begin
            single_click<=0; double_click<=0;
            if (!waiting) begin
                if (press) begin
                 waiting<=1; counter<=0;
                  end
            end 
            else if (press) begin
                double_click<=1;
                 waiting<=0;
            end 
            else if (counter==N-1)
             begin
                single_click<=1; waiting<=0;
            end 
            else
             counter<=counter+1'b1;
```

</details>

### 2. Module `Key_Debounce` — [`rtl/Key_Debounce.v`](rtl/Key_Debounce.v)
- **Source Lines:** `23` | **SHA-256:** `73f8b05a`

| Direction | Type | Width | Signal(s) |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk, rst, key_in` |
| `output` | `reg` | `1-bit` | `press` |

<details><summary>View Source Header Excerpt</summary>

```verilog
module Key_Debounce #(parameter N=503571)(
    input wire clk, rst, key_in,
    output reg press
);
    (* ASYNC_REG = "TRUE" *) reg key_ff1, key_ff2;
    reg key_stable;
    reg [(N>1?$clog2(N):1)-1:0] counter;
    always @(posedge clk) begin
        if (rst) begin
            key_ff1<=1; key_ff2<=1; key_stable<=1;
            counter<=0; press<=0;
        end else begin
            key_ff1<=key_in; key_ff2<=key_ff1;
            press<=0;
            if (key_ff2==key_stable) counter<=0;
            else if (counter==N-1) begin
                key_stable<=key_ff2; counter<=0;
                if (!key_ff2) press<=1;
            end else counter<=counter+1'b1;
        end
    end
endmodule
```

</details>

### 3. Module `VGA_Image_640x480` — [`rtl/VGA_Image_640x480.v`](rtl/VGA_Image_640x480.v)
- **Source Lines:** `89` | **SHA-256:** `87bdf27b`

**Parameters / Localparams:**

- `parameter DEBOUNCE_N=503571, CLICK_N=7553571`

| Direction | Type | Width | Signal(s) |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk, LOCKED, pixel_data` |
| `input` | `wire` | `[3:0]` | `keys_n` |
| `output` | `wire` | `[18:0]` | `pixel_addr` |
| `output` | `reg` | `1-bit` | `video_on, hsync, vsync` |
| `output` | `wire` | `[23:0]` | `RGB` |

<details><summary>View Source Header Excerpt</summary>

```verilog
module VGA_Image_640x480 #(
    parameter DEBOUNCE_N=503571, CLICK_N=7553571
)(
    input wire clk, LOCKED, pixel_data,
    input wire [3:0] keys_n,
    output wire [18:0] pixel_addr,
    output reg video_on, hsync, vsync,
    output wire [23:0] RGB
);
    reg [18:0] scan_addr, addr_d;
    reg [9:0] scan_x, scan_y, x_d, y_d;
    reg issued_all, valid_d, ready;
    assign pixel_addr=issued_all ? 19'd0 : scan_addr;
    reg line_buffer [0:639];
    reg left_pixel;
    wire edge_pixel=((x_d!=0) && (pixel_data ^ left_pixel)) |
                    ((y_d!=0) && (pixel_data ^ line_buffer[x_d]));
    always @(posedge clk) begin
        if(!LOCKED) begin
            scan_addr<=0; scan_x<=0; scan_y<=0;
            addr_d<=0; x_d<=0; y_d<=0;
            issued_all<=0; valid_d<=0; ready<=0; left_pixel<=0;
        end else begin
            valid_d<=!issued_all;
            if(!issued_all) begin
                addr_d<=scan_addr; x_d<=scan_x; y_d<=scan_y;
```

</details>

### 4. Module `VGA_Sync` — [`rtl/VGA_Sync.v`](rtl/VGA_Sync.v)
- **Source Lines:** `119` | **SHA-256:** `e01a89ab`

**Parameters / Localparams:**

- `localparam H_DISPLAY = 640`
- `localparam H_FP      = 16`
- `localparam H_SYNC    = 96`
- `localparam H_BP      = 48`
- `localparam H_TOTAL   = H_DISPLAY + H_FP +`
- `localparam V_DISPLAY = 480`
- `localparam V_FP      = 10`
- `localparam V_SYNC    = 2`
- `localparam V_BP      = 33`
- `localparam V_TOTAL   = V_DISPLAY + V_FP +`
- `localparam SHOW_BARS = 1'b0`

| Direction | Type | Width | Signal(s) |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk` |
| `input` | `wire` | `1-bit` | `LOCKED` |
| `output` | `wire` | `1-bit` | `video_on` |
| `output` | `wire` | `1-bit` | `hsync` |
| `output` | `wire` | `1-bit` | `vsync` |
| `output` | `reg` | `[23:0]` | `RGB` |

<details><summary>View Source Header Excerpt</summary>

```verilog
module VGA_Sync(
    input wire clk,
    input wire LOCKED,
    output wire video_on,
    output wire hsync,
    output wire vsync,
    output reg [23:0] RGB
);

    localparam H_DISPLAY = 640;
    localparam H_FP      = 16;
    localparam H_SYNC    = 96;
    localparam H_BP      = 48;
    localparam H_TOTAL   = H_DISPLAY + H_FP +
                           H_SYNC + H_BP;

    localparam V_DISPLAY = 480;
    localparam V_FP      = 10;
    localparam V_SYNC    = 2;
    localparam V_BP      = 33;
    localparam V_TOTAL   = V_DISPLAY + V_FP +
                           V_SYNC + V_BP;

    localparam SHOW_BARS = 1'b0;

    reg [9:0] h_count = 10'd0;
```

</details>

### 5. Module `View_Control` — [`rtl/View_Control.v`](rtl/View_Control.v)
- **Source Lines:** `50` | **SHA-256:** `6ca362b5`

**Parameters / Localparams:**

- `parameter DEBOUNCE_N=503571, CLICK_N=7553571`

| Direction | Type | Width | Signal(s) |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk, rst` |
| `input` | `wire` | `[3:0]` | `keys_n` |
| `output` | `reg` | `[1:0]` | `zoom` |
| `output` | `reg` | `[9:0]` | `offset_x, offset_y` |

<details><summary>View Source Header Excerpt</summary>

```verilog
module View_Control #(
    parameter DEBOUNCE_N=503571, CLICK_N=7553571
)(
    input wire clk, rst,
    input wire [3:0] keys_n,
    output reg [1:0] zoom,
    output reg [9:0] offset_x, offset_y
);
    wire [3:0] press;
    genvar i;
    generate for(i=0;i<4;i=i+1) begin: keys
        Key_Debounce #(.N(DEBOUNCE_N)) db
            (.clk(clk),.rst(rst),.key_in(keys_n[i]),.press(press[i]));
    end endgenerate
    wire right_evt, up_evt, left_evt, down_evt;
    Key_Click #(.N(CLICK_N)) k1
        (.clk(clk),.rst(rst),.press(press[0]),.single_click(right_evt),.double_click(up_evt));
    Key_Click #(.N(CLICK_N)) k2
        (.clk(clk),.rst(rst),.press(press[1]),.single_click(left_evt),.double_click(down_evt));

    reg [1:0] next_zoom;
    integer nx, ny, old_w, old_h, new_w, new_h;
    always @* begin
        next_zoom=zoom;
        nx=offset_x; ny=offset_y;
        old_w=640>>zoom; old_h=480>>zoom;
```

</details>

### 6. Module `tb_keys` — [`sim/tb_keys.sv`](sim/tb_keys.sv)
- **Source Lines:** `71` | **SHA-256:** `ba335c2f`

<details><summary>View Source Header Excerpt</summary>

```verilog
module tb_keys;
    reg clk=0, locked=0;
    reg [3:0] keys_n=4'b1111;
    reg pixels[0:307199];
    reg pixel_data=0;
    wire [18:0] addr;
    wire video_on,hsync,vsync;
    wire [23:0] rgb;
    VGA_Image_640x480 #(.DEBOUNCE_N(4),.CLICK_N(40)) dut
        (.clk(clk),.LOCKED(locked),.keys_n(keys_n),.pixel_data(pixel_data),
         .pixel_addr(addr),.video_on(video_on),.hsync(hsync),.vsync(vsync),.RGB(rgb));
    always #5 clk=~clk;
    always @(posedge clk) pixel_data<=pixels[addr];
    task cycles(input integer n);
        repeat(n) @(negedge clk);
    endtask
    task click(input integer k);
        keys_n[k]=0; cycles(10); keys_n[k]=1; cycles(10);
    endtask
    task check_view(input integer z,x,y);
        if(dut.zoom!==z || dut.offset_x!==x || dut.offset_y!==y)
            $fatal(1,"view mismatch: actual %0d %0d %0d expected %0d %0d %0d",dut.zoom,dut.offset_x,dut.offset_y,z,x,y);
    endtask
    integer i,x,y,idx,edge_count=0;
    reg expected;
    initial begin
```

</details>

### 7. Module `tb_VGA_Image_640x480` — [`sim/tb_VGA_Image_640x480.v`](sim/tb_VGA_Image_640x480.v)
- **Source Lines:** `29` | **SHA-256:** `5e1e2b10`

<details><summary>View Source Header Excerpt</summary>

```verilog
module tb_VGA_Image_640x480;
    reg clk = 0;
    reg LOCKED = 0;
    wire [18:0] pixel_addr;
    reg pixel_data = 0;
    wire video_on, hsync, vsync;
    wire [23:0] RGB;
    reg rom [0:307199];

    VGA_Image_640x480 dut (
        .clk(clk), .LOCKED(LOCKED), .pixel_data(pixel_data),
        .pixel_addr(pixel_addr), .video_on(video_on),
        .hsync(hsync), .vsync(vsync), .RGB(RGB)
    );
    always #20 clk = ~clk;
    initial $readmemb("image_bw_640x480.mem", rom);
    always @(posedge clk)
        pixel_data <= rom[pixel_addr];

    initial begin
        #115 LOCKED = 1;
        #16900000;
        $finish;
    end
endmodule
```

</details>

---

## Constraints & XDC Reference

### [`constraints/const.xdc`](constraints/const.xdc) (16 active directives)
```tcl
set_property PACKAGE_PIN U18 [get_ports {clk_50MHz}]
set_property IOSTANDARD LVCMOS33 [get_ports {clk_50MHz}]
create_clock -name pl_clk -period 20.000 [get_ports {clk_50MHz}]
set_property PACKAGE_PIN V16 [get_ports {oen_0}]
set_property IOSTANDARD LVCMOS33 [get_ports {oen_0}]
set_property DRIVE 12 [get_ports {oen_0}]
set_property PACKAGE_PIN U13 [get_ports {TMDS_Clk_p_0}]
set_property PACKAGE_PIN V13 [get_ports {TMDS_Clk_n_0}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Clk_p_0}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Clk_n_0}]
set_property PACKAGE_PIN W14 [get_ports {TMDS_Data_p_0[0]}]
set_property PACKAGE_PIN Y18 [get_ports {TMDS_Data_p_0[1]}]
set_property PACKAGE_PIN Y16 [get_ports {TMDS_Data_p_0[2]}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Data_p_0[0]}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Data_p_0[1]}]
set_property IOSTANDARD TMDS_33 [get_ports {TMDS_Data_p_0[2]}]
```

### [`constraints/keys.xdc`](constraints/keys.xdc) (4 active directives)
```tcl
set_property -dict {PACKAGE_PIN M15 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {keys_n[0]}]
set_property -dict {PACKAGE_PIN M14 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {keys_n[1]}]
set_property -dict {PACKAGE_PIN L17 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {keys_n[2]}]
set_property -dict {PACKAGE_PIN L16 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {keys_n[3]}]
```

---

## Memory / Filter Coefficient Analysis (`.coe` / `.mem`)

| File | Radix | Word Count | Min | Max | Mean | Sample Head |
| --- | :---: | :---: | :---: | :---: | :---: | --- |
| [`assets/image_bw_640x480.coe`](assets/image_bw_640x480.coe) | `2` | `307,200` | `—` | `—` | `—` | `0, 0, 0, 0, 0` |
| [`assets/image_bw_640x480.mem`](assets/image_bw_640x480.mem) | — | `307,200` lines | — | — | — | — |

---

## Scripts, Automation & Reports

| Artifact | Type | Lines / Size | Link |
| --- | :---: | :---: | :---: |
| `build_camera_image.py` | `.py` | `24` lines | [`scripts/build_camera_image.py`](scripts/build_camera_image.py) |
| `build_debug_image.py` | `.py` | `33` lines | [`scripts/build_debug_image.py`](scripts/build_debug_image.py) |
| `build_image.py` | `.py` | `67` lines | [`scripts/build_image.py`](scripts/build_image.py) |
| `install_keys_live.tcl` | `.tcl` | `48` lines | [`scripts/install_keys_live.tcl`](scripts/install_keys_live.tcl) |
| `program_keys_live.tcl` | `.tcl` | `38` lines | [`scripts/program_keys_live.tcl`](scripts/program_keys_live.tcl) |
| `vivado_live_bridge.tcl` | `.tcl` | `107` lines | [`scripts/vivado_live_bridge.tcl`](scripts/vivado_live_bridge.tcl) |
| `vivado_monitor.tcl` | `.tcl` | `55` lines | [`scripts/vivado_monitor.tcl`](scripts/vivado_monitor.tcl) |

---

## Complete File-by-File Inventory (with SHA-256)

| # | Relative Path | Type | Size | Lines | SHA-256 (8) |
| :---: | --- | :---: | :---: | :---: | :---: |
| 1 | [`.gitignore`](.gitignore) | `—` | 0.5 KB | bin | `bad346e4` |
| 2 | [`assets/camera_expected_edges.png`](assets/camera_expected_edges.png) | `.png` | 6.2 KB | bin | `6d861b47` |
| 3 | [`assets/debug_expected_edges.png`](assets/debug_expected_edges.png) | `.png` | 2.4 KB | bin | `61a1db5a` |
| 4 | [`assets/image_bw_640x480.coe`](assets/image_bw_640x480.coe) | `.coe` | 900.1 KB | 307202 | `0e96a90b` |
| 5 | [`assets/image_bw_640x480.mem`](assets/image_bw_640x480.mem) | `.mem` | 600.0 KB | 307200 | `d3be77aa` |
| 6 | [`assets/image_bw_640x480.png`](assets/image_bw_640x480.png) | `.png` | 5.2 KB | bin | `629526fa` |
| 7 | [`constraints/const.xdc`](constraints/const.xdc) | `.xdc` | 1.4 KB | 31 | `447fce34` |
| 8 | [`constraints/keys.xdc`](constraints/keys.xdc) | `.xdc` | 0.4 KB | 5 | `3d4b1807` |
| 9 | [`docs/architecture.svg`](docs/architecture.svg) | `.svg` | 5.9 KB | 70 | `2e38201d` |
| 10 | [`docs/banner.svg`](docs/banner.svg) | `.svg` | 4.3 KB | 58 | `993d825a` |
| 11 | [`docs/RTL_DEEP_DIVE.md`](docs/RTL_DEEP_DIVE.md) | `.md` | 6.4 KB | 141 | `dc572543` |
| 12 | [`docs/VERIFICATION_AND_REPORTS.md`](docs/VERIFICATION_AND_REPORTS.md) | `.md` | 5.3 KB | 75 | `f3118051` |
| 13 | [`LICENSE`](LICENSE) | `—` | 1.1 KB | bin | `866df8cf` |
| 14 | [`ORIGINAL_NOTES_FA.txt`](ORIGINAL_NOTES_FA.txt) | `.txt` | 3.4 KB | 59 | `ac6bed7a` |
| 15 | [`reports/hardware_output_screenshot.png`](reports/hardware_output_screenshot.png) | `.png` | 5.2 KB | bin | `aa8fa192` |
| 16 | [`reports/hdmi_clocks.txt`](reports/hdmi_clocks.txt) | `.txt` | 2.9 KB | 76 | `e4a0764d` |
| 17 | [`reports/hdmi_drc.txt`](reports/hdmi_drc.txt) | `.txt` | 1.4 KB | 41 | `7499bb8f` |
| 18 | [`reports/hdmi_pins.txt`](reports/hdmi_pins.txt) | `.txt` | 118.8 KB | 442 | `883942f6` |
| 19 | [`reports/hdmi_timing.txt`](reports/hdmi_timing.txt) | `.txt` | 27.4 KB | 439 | `49656a8c` |
| 20 | [`rtl/Key_Click.v`](rtl/Key_Click.v) | `.v` | 0.8 KB | 30 | `63cc98d0` |
| 21 | [`rtl/Key_Debounce.v`](rtl/Key_Debounce.v) | `.v` | 0.7 KB | 23 | `73f8b05a` |
| 22 | [`rtl/VGA_Image_640x480.v`](rtl/VGA_Image_640x480.v) | `.v` | 3.4 KB | 89 | `87bdf27b` |
| 23 | [`rtl/VGA_Sync.v`](rtl/VGA_Sync.v) | `.v` | 2.9 KB | 119 | `e01a89ab` |
| 24 | [`rtl/View_Control.v`](rtl/View_Control.v) | `.v` | 1.8 KB | 50 | `6ca362b5` |
| 25 | [`scripts/build_camera_image.py`](scripts/build_camera_image.py) | `.py` | 3.6 KB | 24 | `51f3d306` |
| 26 | [`scripts/build_debug_image.py`](scripts/build_debug_image.py) | `.py` | 1.7 KB | 33 | `cd081255` |
| 27 | [`scripts/build_image.py`](scripts/build_image.py) | `.py` | 3.3 KB | 67 | `1b989777` |
| 28 | [`scripts/install_keys_live.tcl`](scripts/install_keys_live.tcl) | `.tcl` | 2.3 KB | 48 | `bb06b4fd` |
| 29 | [`scripts/program_keys_live.tcl`](scripts/program_keys_live.tcl) | `.tcl` | 2.1 KB | 38 | `afabfb9c` |
| 30 | [`scripts/vivado_live_bridge.tcl`](scripts/vivado_live_bridge.tcl) | `.tcl` | 4.4 KB | 107 | `8045b94d` |
| 31 | [`scripts/vivado_monitor.tcl`](scripts/vivado_monitor.tcl) | `.tcl` | 1.8 KB | 55 | `5cdf4464` |
| 32 | [`sim/tb_keys.sv`](sim/tb_keys.sv) | `.sv` | 3.0 KB | 71 | `ba335c2f` |
| 33 | [`sim/tb_VGA_Image_640x480.v`](sim/tb_VGA_Image_640x480.v) | `.v` | 0.8 KB | 29 | `5e1e2b10` |

---

## Simulation, Synthesis & Hardware Bring-Up Playbook

### Behavioral Simulation (Vivado `xsim`)
```tcl
# 1. Create project targeting your Xilinx device (e.g., xc7z020clg400-2)
create_project sim_work ./sim_work -part xc7z020clg400-2 -force

# 2. Add design sources, testbenches, and constraints from this repository
# 3. Set the desired testbench module as top in sim_1
update_compile_order -fileset sim_1

# 4. Launch behavioral simulation and run to completion
launch_simulation
run all
```

### Synthesis, Implementation & Bitstream Flow
```tcl
launch_runs synth_1 -jobs 4
wait_on_run synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
open_run impl_1
report_timing_summary -file timing_summary.rpt
report_drc -file drc_report.rpt
report_utilization -file utilization.rpt
```

### Engineering Best Practices & Verification Checklist
- [x] Auto-generated Vivado build folders (`.runs/`, `.cache/`, `.sim/`, `.Xil/`, `ipshared/`) excluded via `.gitignore`.
- [x] Clock constraints (`create_clock`) and I/O standards (`LVCMOS33` / `TMDS_33`) separated cleanly in `.xdc` files.
- [x] Testbenches kept alongside RTL designs for repeatable behavioral verification.
- [x] SHA-256 digests recorded for every tracked artifact for reproducibility and integrity audits.

### Troubleshooting Guide
| Symptom | Likely Root Cause | Resolution |
| --- | --- | --- |
| `ZPS7-1` DRC warning | Pure-PL Zynq-7000 design without ARM PS7 block | Safe to ignore for JTAG-only PL programming; instantiate PS7 if booting from SD/QSPI. |
| Missing IP core warning | Third-party IP (e.g., Digilent `rgb2dvi`) not bundled | Add the licensed IP repository path in **Project Settings → IP → Repository**. |
| Simulation timeout / flat output | `LOCKED` or active-low reset not released | Verify reset polarity and PLL lock wait window in the testbench. |
| Timing slack negative | High fanout or unpipelined combinational path | Inspect failing paths with `report_timing -npaths 10` and add pipeline registers. |

---

## Author & License

**MohammadSadegh Ghasemi** — Isfahan University of Technology (IUT)  
GitHub: [`@mohammas3983`](https://github.com/mohammas3983) • Licensed under the [MIT License](LICENSE).
