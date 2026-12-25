<div align="center">
  <img src="docs/banner.svg" alt="Zynq-7020 HDMI 640x480 Display Pipeline Banner" width="100%" />

  <br/><br/>

  [![Vivado](https://img.shields.io/badge/Xilinx%20Vivado-2020.1%20Win64-E01E5A?style=for-the-badge&logo=xilinx&logoColor=white)](#getting-started)
  [![Device](https://img.shields.io/badge/Target-xc7z020clg400--2-2EA44F?style=for-the-badge)](#hardware--pin-constraints)
  [![WNS](https://img.shields.io/badge/WNS-%2B35.907%20ns-00C853?style=for-the-badge)](#post-route-timing--drc-verification)
  [![WHS](https://img.shields.io/badge/WHS-%2B0.121%20ns-00C853?style=for-the-badge)](#post-route-timing--drc-verification)
  [![DRC](https://img.shields.io/badge/DRC%20Errors-0-38BDF8?style=for-the-badge)](#post-route-timing--drc-verification)
  [![License](https://img.shields.io/badge/License-MIT-6366F1?style=for-the-badge)](LICENSE)

  <p><strong>English</strong> | <a href="README.fa.md">نسخه فارسی (مستندات کامل)</a></p>
  <p>📚 <strong>Deep-Dive Manuals:</strong> <a href="docs/RTL_DEEP_DIVE.md">RTL Deep Dive &amp; Line-by-Line Guide</a> • <a href="docs/VERIFICATION_AND_REPORTS.md">14-Test Verification Matrix &amp; Bank-34 Pinout Report</a></p>
</div>

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [System Architecture](#system-architecture)
3. [Real-Time Hardware Edge Detection & BRAM Memory Map](#real-time-hardware-edge-detection--bram-memory-map)
4. [Interactive 4-Key Control System](#interactive-4-key-control-system)
5. [Complete RTL Module Reference](#complete-rtl-module-reference)
6. [VGA / HDMI Video Timing Specification](#vga--hdmi-video-timing-specification)
7. [Hardware & Pin Constraints (ALINX AX7Z020)](#hardware--pin-constraints-alinx-ax7z020)
8. [Post-Route Timing, Clock Tree & DRC Verification](#post-route-timing-clock-tree--drc-verification)
9. [Visual Outputs & Reference Captures](#visual-outputs--reference-captures)
10. [Python Asset Pipeline & Vivado Live TCL Tooling](#python-asset-pipeline--vivado-live-tcl-tooling)
11. [Getting Started (Simulation & Synthesis)](#getting-started-simulation--synthesis)
12. [Troubleshooting & Notes](#troubleshooting--notes)
13. [Repository Structure](#repository-structure)

---

## Project Overview

This repository implements a **complete, hardware-verified 640×480 @ 60 Hz HDMI video display and interactive inspection pipeline** targeting the **Xilinx Zynq-7020 SoC (`xc7z020clg400-2`)** on an **ALINX AX7Z020** carrier board using **Vivado 2020.1**.

Unlike a static color-bar test, this design combines:
- A **37.5 KiB Block RAM ROM** storing a 1-bit monochrome `640×480` image (`307,200` pixels).
- **Single-pass streaming edge detection** implemented with a 640-bit internal line buffer and horizontal/vertical XOR gradients.
- A **fully synchronous, metastability-hardened 4-key user interface** supporting **~20 ms debouncing**, **single-click vs. double-click disambiguation (~300 ms window)**, **centered multi-level zoom (`1×`, `2×`, `4×`)**, and **clamped 2D panning (`32 px` steps)**.
- **Python image-to-COE/MEM asset builders** and **automated Vivado TCL live programming & monitoring scripts**.
- **Verified post-route static timing closure** with **`+35.907 ns` WNS**, **`+0.121 ns` WHS**, and **`0` DRC errors**.

---

## System Architecture

<div align="center">
  <img src="docs/architecture.svg" alt="End-to-End Hardware Architecture" width="100%" />
</div>

### Control & Data Flow Sequence

```mermaid
sequenceDiagram
    participant K as PL User Keys (keys_n[3:0])
    participant DB as Key_Debounce (x4, ~20 ms)
    participant KC as Key_Click (x2, ~300 ms)
    participant VC as View_Control
    participant IMG as VGA_Image_640x480
    participant BRAM as blk_mem_gen_0 (ROM)
    participant DVI as rgb2dvi IP (TMDS 5x)

    Note over IMG,BRAM: Power-Up / LOCKED Scan Phase (307,200 cycles)
    IMG->>BRAM: scan_addr (0..307,199)
    BRAM-->>IMG: pixel_data (1-bit)
    IMG->>IMG: Compute edge_pixel using line_buffer[640] & left_pixel

    Note over K,VC: Runtime Interactive Viewport Control
    K->>DB: Active-low key press (M15/M14/L17/L16)
    DB-->>KC: Synchronized 1-cycle press pulse
    KC-->>VC: single_click (Right/Left) | double_click (Up/Down)
    VC->>VC: Centered zoom (1x/2x/4x) & clamped offset (32 px step)
    VC-->>IMG: zoom[1:0], offset_x[9:0], offset_y[9:0]
    IMG-->>DVI: 24-bit RGB, hsync, vsync, video_on
```

---

## Real-Time Hardware Edge Detection & BRAM Memory Map

### Block RAM Image Storage
The source frame is packed as **1 bit per pixel** inside a Xilinx Single-Port Block Memory Generator ROM:

| Parameter | Value | Calculation |
| --- | :---: | --- |
| **Resolution** | `640 × 480` | Standard VGA / 480p active frame |
| **Memory Depth** | `307,200` words | `640 × 480` |
| **Data Width** | `1 bit` | `1` = White, `0` = Black |
| **Address Width** | `19 bits` | `⌈log₂(307,200)⌉ = 19` (`0..307,199`) |
| **Total Storage** | **`37.5 KiB`** | `307,200 bits = 38,400 bytes` |
| **Addressing Order** | Row-Major | `pixel_addr = y × 640 + x` |

### Hardware XOR Edge Operator (`VGA_Image_640x480.v`)
During initialization (`!issued_all`), the RTL scans the entire image sequentially and compares every incoming pixel against:
1. Its **left neighbor** (`left_pixel` register), and
2. Its **upper neighbor** (stored in a 1-row `line_buffer [0:639]`).

```verilog
wire edge_pixel = ((x_d != 0) && (pixel_data ^ left_pixel)) |
                  ((y_d != 0) && (pixel_data ^ line_buffer[x_d]));
```

This achieves a **2-tap hardware edge detector** with **zero multipliers**, **zero frame-buffer duplication**, and only **641 bits** of local state!

---

## Interactive 4-Key Control System

### Physical Key Mapping (`keys.xdc`)
All four keys are active-low with internal FPGA pull-ups (`PULLUP true`, `LVCMOS33`).

| Port | Package Pin | Function (Single Click) | Function (Double Click) |
| --- | :---: | --- | --- |
| `keys_n[0]` | `M15` | Pan **Right** (`offset_x += 32`) | Pan **Up** (`offset_y -= 32`) |
| `keys_n[1]` | `M14` | Pan **Left** (`offset_x -= 32`) | Pan **Down** (`offset_y += 32`) |
| `keys_n[2]` | `L17` | **Zoom In** (`1× → 2× → 4×`) | — |
| `keys_n[3]` | `L16` | **Zoom Out** (`4× → 2× → 1×`) | — |

### Zoom Window & Centered Re-Anchoring
When zooming between levels, `View_Control.v` keeps the center of the user's current viewport stationary and clamps coordinates strictly within `[0, 640 - new_w]` and `[0, 480 - new_h]`:

| `zoom[1:0]` | Scale Factor | Viewport Size (`new_w × new_h`) | Valid `offset_x` Range | Valid `offset_y` Range |
| :---: | :---: | :---: | :---: | :---: |
| `2'd0` | **1×** | `640 × 480` | `0` | `0` |
| `2'd1` | **2×** | `320 × 240` | `0 .. 320` | `0 .. 240` |
| `2'd2` | **4×** | `160 × 120` | `0 .. 480` | `0 .. 360` |

### Timing Calibration at `f_pix = 25.179 MHz`
- **Debounce Window:** `DEBOUNCE_N = 503,571` cycles → `503,571 / 25.179 MHz ≈` **`20.0 ms`**
- **Click Disambiguation Window:** `CLICK_N = 7,553,571` cycles → `7,553,571 / 25.179 MHz ≈` **`300.0 ms`**

---

## Complete RTL Module Reference

| Module | File | Key Parameters | Ports (Direction & Width) | Responsibility |
| --- | --- | --- | --- | --- |
| **`VGA_Image_640x480`** | `rtl/VGA_Image_640x480.v` | `DEBOUNCE_N`, `CLICK_N` | In: `clk`, `LOCKED`, `pixel_data`, `keys_n[3:0]`<br/>Out: `pixel_addr[18:0]`, `video_on`, `hsync`, `vsync`, `RGB[23:0]` | Top-level video pipeline, ROM scanner, line-buffer XOR edge detector, viewport mapper, and sync generator |
| **`View_Control`** | `rtl/View_Control.v` | `DEBOUNCE_N`, `CLICK_N` | In: `clk`, `rst`, `keys_n[3:0]`<br/>Out: `zoom[1:0]`, `offset_x[9:0]`, `offset_y[9:0]` | Instantiates 4× debouncers and 2× click detectors; computes centered zoom & clamped pan offsets |
| **`Key_Debounce`** | `rtl/Key_Debounce.v` | `N = 503571` | In: `clk`, `rst`, `key_in`<br/>Out: `press` | 2-FF `ASYNC_REG` synchronizer + stable-state counter generating a clean 1-cycle falling-edge pulse |
| **`Key_Click`** | `rtl/Key_Click.v` | `N = 7553571` | In: `clk`, `rst`, `press`<br/>Out: `single_click`, `double_click` | Two-state FSM distinguishing single clicks (timeout) from double clicks (second pulse inside window) |
| **`VGA_Sync`** | `rtl/VGA_Sync.v` | `SHOW_BARS = 1'b0` | In: `clk`, `LOCKED`<br/>Out: `video_on`, `hsync`, `vsync`, `RGB[23:0]` | Standalone 640×480@60Hz timing generator and optional test-bar generator |

---

## VGA / HDMI Video Timing Specification

Standard **640×480 @ 60 Hz** timing constants verified in `VGA_Sync.v`:

| Axis | Active Display | Front Porch | Sync Pulse | Back Porch | Total | Polarity |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Horizontal** | `640 px` | `16 px` | `96 px` | `48 px` | **`800 px`** | Active-Low |
| **Vertical** | `480 lines` | `10 lines` | `2 lines` | `33 lines` | **`525 lines`** | Active-Low |

- **Pixel Clock:** `800 × 525 × 60 Hz = 25.200 MHz` (MMCM generated: **`25.179 MHz`**, period `39.716 ns`).
- **TMDS Serial Clock (5× DDR):** **`125.897 MHz`**, period `7.943 ns`.

---

## Hardware & Pin Constraints (ALINX AX7Z020)

From [`constraints/const.xdc`](constraints/const.xdc) and [`constraints/keys.xdc`](constraints/keys.xdc):

| Signal | Package Pin | I/O Standard | Notes |
| --- | :---: | :---: | --- |
| `clk_50MHz` | `U18` | `LVCMOS33` | `create_clock -period 20.000` (50.000 MHz PL oscillator) |
| `oen_0` | `V16` | `LVCMOS33` | HDMI output enable (`DRIVE 12`) |
| `TMDS_Clk_p_0` / `_n_0` | `U13` / `V13` | `TMDS_33` | Differential HDMI clock |
| `TMDS_Data_p_0[0]` / `_n_0[0]` | `W14` / `Y14` | `TMDS_33` | TMDS Lane 0 (Blue) |
| `TMDS_Data_p_0[1]` / `_n_0[1]` | `Y18` / `Y19` | `TMDS_33` | TMDS Lane 1 (Green) |
| `TMDS_Data_p_0[2]` / `_n_0[2]` | `Y16` / `Y17` | `TMDS_33` | TMDS Lane 2 (Red) |
| `keys_n[0..3]` | `M15, M14, L17, L16` | `LVCMOS33` | `PULLUP true`, active-low user keys |

> *Note: Paired `_n` TMDS data pins are placed automatically by `OBUFDS`.*

---

## Post-Route Timing, Clock Tree & DRC Verification

All numbers below come verbatim from Vivado **2020.1** post-route reports in [`reports/`](reports/):

### Static Timing Summary (`reports/hdmi_timing.txt`)

| Metric | Result | Failing Endpoints | Total Endpoints | Verdict |
| --- | :---: | :---: | :---: | :---: |
| **WNS** (Setup) | **`+35.907 ns`** | `0` | `176` | ✅ **MET** |
| **TNS** (Setup) | **`0.000 ns`** | `0` | `176` | ✅ **MET** |
| **WHS** (Hold) | **`+0.121 ns`** | `0` | `176` | ✅ **MET** |
| **THS** (Hold) | **`0.000 ns`** | `0` | `176` | ✅ **MET** |
| **WPWS** (Pulse Width) | **`+6.351 ns`** | `0` | `127` | ✅ **MET** |
| **TPWS** (Pulse Width) | **`0.000 ns`** | `0` | `127` | ✅ **MET** |

### Clock Summary (`reports/hdmi_clocks.txt`)

| Clock Name | Period (ns) | Frequency (MHz) | Attributes |
| --- | :---: | :---: | --- |
| `clk_50MHz` | `20.000` | `50.000` | `P` (Primary input) |
| `clk_out1_design_1_clk_wiz_0_0` | `39.716` | `25.179` | `P, G, A` (Pixel clock) |
| `clk_out2_design_1_clk_wiz_0_0` | `7.943` | `125.897` | `P, G, A` (TMDS 5× clock) |
| `design_1_i/rgb2dvi_0/U0/SerialClk` | `7.943` | `125.897` | `P, G` (Serializer clock) |

### DRC Report (`reports/hdmi_drc.txt`)
- **Errors:** `0`
- **Warnings:** `1` — `ZPS7-1` (*"PS7 block required"*, expected for a pure-PL design targeting Zynq-7020).

---

## Visual Outputs & Reference Captures

| Real Hardware Output (`reports/hardware_output_screenshot.png`) | Source 640×480 Binary Frame (`assets/image_bw_640x480.png`) |
| :---: | :---: |
| ![Hardware Output](reports/hardware_output_screenshot.png) | ![Binary Source Image](assets/image_bw_640x480.png) |

| Expected Camera Edge Map (`assets/camera_expected_edges.png`) | Expected Debug Pattern (`assets/debug_expected_edges.png`) |
| :---: | :---: |
| ![Camera Expected Edges](assets/camera_expected_edges.png) | ![Debug Expected Edges](assets/debug_expected_edges.png) |

---

## Python Asset Pipeline & Vivado Live TCL Tooling

| Script | Purpose |
| --- | --- |
| `scripts/build_image.py` | Converts an input image into 1-bit `640×480` `.png`, `.coe` (Block RAM init), and `.mem` (Verilog simulation). |
| `scripts/build_camera_image.py` | Generates camera-test binary frames and expected edge-detection reference PNGs. |
| `scripts/build_debug_image.py` | Generates synthetic debug patterns for hardware bring-up validation. |
| `scripts/install_keys_live.tcl` | Connects PL user keys and constraints into an open Vivado project. |
| `scripts/program_keys_live.tcl` | Programs the generated bitstream onto the Zynq-7020 via Hardware Manager. |
| `scripts/vivado_live_bridge.tcl` | Automates remote TCL command execution and status reporting. |
| `scripts/vivado_monitor.tcl` | Monitors build/implementation progress and logs live statuses. |

---

## Getting Started (Simulation & Synthesis)

### Prerequisites
- **Xilinx Vivado 2020.1+** targeting `xc7z020clg400-2`
- **Digilent `rgb2dvi` IP** (required for HDMI synthesis; excluded here due to third-party licensing)
- **Python 3.9+** with `Pillow` / `numpy` (optional, for regenerating `.coe`/`.mem` assets)

### Step-by-Step Setup
1. Create a new Vivado RTL project targeting **`xc7z020clg400-2`**.
2. Add all Verilog files from `rtl/` as **Design Sources**.
3. Add `sim/tb_VGA_Image_640x480.v` and `sim/tb_keys.sv` as **Simulation Sources**.
4. Add `constraints/const.xdc` and `constraints/keys.xdc` as **Constraints**.
5. Instantiate a `Block Memory Generator` configured as **Single Port ROM**, **1-bit × 307,200**, initialized with `assets/image_bw_640x480.coe`.
6. Instantiate `clk_wiz_0` (`50 MHz → 25.179 MHz & 125.897 MHz`) and Digilent `rgb2dvi_0` (`TMDS`).
7. Run **Behavioral Simulation** (`tb_keys.sv` validates debounce/click/zoom/pan with small parameters) or **Synthesis → Implementation → Generate Bitstream**.

---

## Troubleshooting & Notes

- **`ZPS7-1` DRC Warning:** Normal on pure-PL Zynq designs without a PS7 block. Safe to ignore when booting/programming purely over JTAG.
- **No HDMI Signal:** Verify `oen_0` (`V16`) is driven high (`1'b1`) and confirm that your carrier board matches the ALINX AX7Z020 TMDS pinout.
- **Inverted/Bouncing Keys:** Ensure `PULLUP true` is retained in `keys.xdc` and `DEBOUNCE_N` matches your pixel clock frequency.

---

## Repository Structure

```text
FPGA-HDMI-Display-KeyControl/
├── docs/
│   ├── banner.svg                      # Project hero banner
│   └── architecture.svg                # Vector block diagram
├── rtl/
│   ├── VGA_Image_640x480.v             # Top-level edge detector & video pipeline
│   ├── View_Control.v                  # Centered zoom (1x/2x/4x) & clamped pan
│   ├── Key_Debounce.v                  # 2-FF ASYNC_REG synchronizer + debouncer
│   ├── Key_Click.v                     # Single/double-click FSM
│   └── VGA_Sync.v                      # Standalone 640x480@60Hz sync generator
├── sim/
│   ├── tb_VGA_Image_640x480.v          # Frame timing & address testbench
│   └── tb_keys.sv                      # SystemVerilog key/zoom/pan testbench
├── constraints/
│   ├── const.xdc                       # Clock, HDMI enable, TMDS differential pairs
│   └── keys.xdc                        # 4x active-low PL user keys
├── scripts/
│   ├── build_image.py                  # Image -> .coe / .mem / .png
│   ├── build_camera_image.py           # Camera frame & expected edge map
│   ├── build_debug_image.py            # Synthetic debug pattern builder
│   └── *.tcl                           # Live Vivado automation scripts
├── assets/
│   ├── image_bw_640x480.coe            # BRAM init file (37.5 KiB)
│   ├── image_bw_640x480.mem            # Simulation memory file
│   └── *.png                           # Reference source & edge images
├── reports/
│   ├── hdmi_timing.txt                 # Post-route timing summary (+35.907 ns WNS)
│   ├── hdmi_clocks.txt                 # MMCM / TMDS clock report
│   ├── hdmi_drc.txt                    # DRC report (0 errors)
│   ├── hdmi_pins.txt                   # Pin placement report
│   └── hardware_output_screenshot.png  # Captured hardware output
├── README.md                           # English documentation
├── README.fa.md                        # Persian (RTL) documentation
├── .gitignore
└── LICENSE                             # MIT
```

---

<div align="center">
  <strong>MohammadSadegh Ghasemi</strong> — Isfahan University of Technology (IUT)<br/>
  GitHub: <a href="https://github.com/mohammas3983">@mohammas3983</a>
</div>
