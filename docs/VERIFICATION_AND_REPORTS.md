# Verification, Timing Closure & Hardware I/O Report

<p><a href="../README.md">← Back to Main README</a> | <a href="../README.fa.md">نسخه فارسی</a></p>

This document details **all automated simulation assertions**, **post-route static timing closure**, **clock tree analysis**, **DRC checks**, and **IO Bank 34 physical pinout** from Vivado **2020.1** on `xc7z020clg400-2`.

---

## 1. Self-Checking SystemVerilog Testbench (`sim/tb_keys.sv`)

The testbench instantiates `VGA_Image_640x480 #(.DEBOUNCE_N(4), .CLICK_N(40))` so full behavioral simulation completes rapidly in `xsim` while testing **exact RTL control logic**.

### Verification Matrix (Every Assertion Enforced via `$fatal(1, ...)`)

| # | Test Case | Stimulus | Expected Outcome | Result |
| :---: | --- | --- | --- | :---: |
| **1** | **Full-Frame Edge Parity** | Load `image_bw_640x480.mem`, assert `LOCKED`, wait for `dut.ready` | Every single one of `307,200` pixels in `dut.edge_mem` matches software XOR reference (`x!=0` left & `y!=0` up) | `EDGE_ALL_PASS` |
| **2** | **Contact Bounce Rejection** | Press `keys_n[2]=0` for `2` cycles (< `DEBOUNCE_N=4`), release for `12` | No zoom event; viewport remains `(zoom=0, x=0, y=0)` | PASS |
| **3** | **Held-Key Single Event** | Hold `keys_n[2]=0` for `100` cycles | Triggers **exactly one** zoom-in step → `(1, 160, 120)`, not continuous zooming | PASS |
| **4** | **Pan Right (Single Click)** | Single click `keys_n[0]` + wait `50` cycles (> `CLICK_N=40`) | `offset_x += 32` → `(1, 192, 120)` | PASS |
| **5** | **Pan Up (Double Click)** | Double click `keys_n[0]` + wait `50` cycles | `offset_y -= 32` → `(1, 192, 88)` | PASS |
| **6** | **Pan Left (Single Click)** | Single click `keys_n[1]` + wait `50` cycles | `offset_x -= 32` → `(1, 160, 88)` | PASS |
| **7** | **Pan Down (Double Click)** | Double click `keys_n[1]` + wait `50` cycles | `offset_y += 32` → `(1, 160, 120)` | PASS |
| **8** | **Zoom In to Max (`4×`)** | Click `keys_n[2]` | `(2, 240, 180)` | PASS |
| **9** | **Upper Zoom Clamp** | Click `keys_n[2]` again at `4×` | Clamped safely at `(2, 240, 180)` | PASS |
| **10** | **Zoom Out (`4× → 2×`)** | Click `keys_n[3]` | Re-centered at `(1, 160, 120)` | PASS |
| **11** | **Zoom Out (`2× → 1×`)** | Click `keys_n[3]` | Reset cleanly to `(0, 0, 0)` | PASS |
| **12** | **Pan Clamp at `1×`** | Click `keys_n[0]` at `1×` | Stays clamped at `(0, 0, 0)` | PASS |
| **13** | **Frame-Boundary Latch** | Click `keys_n[2]`, wait for `dut.render_zoom == 1` | `render_x == 160 && render_y == 120` | PASS |
| **14** | **Zoomed Pixel Output** | Check `4,000` consecutive rendered pixels | `video_on` and `RGB` (`24'hFFFFFF` / `24'h000000`) match `edge_mem[(y/2+120)*640 + (x/2+160)]` | `KEYS_AND_ZOOM_PASS` |

---

## 2. Post-Route IO Bank 34 Hardware Pinout (`reports/hdmi_pins.txt`)

All 10 active external I/O signals are placed in **High Range Bank 34**:

| Package Pin | Signal Name | Pin Function | Dir | IO Standard | Drive | Slew | Off-Chip Term | Status |
| :---: | --- | --- | :---: | :---: | :---: | :---: | :---: | :---: |
| `U18` | `clk_50MHz` | `IO_L12P_T1_MRCC_34` | `INPUT` | `LVCMOS33` | — | — | `NONE` | `FIXED` |
| `V16` | `oen_0` | `IO_L18P_T2_34` | `OUTPUT` | `LVCMOS33` | `12 mA` | `SLOW` | `FP_VTT_50` | `FIXED` |
| `U13` | `TMDS_Clk_p_0` | `IO_L3P_T0_DQS_PUDC_B_34` | `OUTPUT` | `TMDS_33` | — | — | `FP_3.3_50` | `FIXED` |
| `V13` | `TMDS_Clk_n_0` | `IO_L3N_T0_DQS_34` | `OUTPUT` | `TMDS_33` | — | — | `FP_3.3_50` | `FIXED` |
| `W14` | `TMDS_Data_p_0[0]` | `IO_L8P_T1_34` | `OUTPUT` | `TMDS_33` | — | — | `FP_3.3_50` | `FIXED` |
| `Y14` | `TMDS_Data_n_0[0]` | `IO_L8N_T1_34` | `OUTPUT` | `TMDS_33` | — | — | `FP_3.3_50` | `FIXED` |
| `Y18` | `TMDS_Data_p_0[1]` | `IO_L17P_T2_34` | `OUTPUT` | `TMDS_33` | — | — | `FP_3.3_50` | `FIXED` |
| `Y19` | `TMDS_Data_n_0[1]` | `IO_L17N_T2_34` | `OUTPUT` | `TMDS_33` | — | — | `FP_3.3_50` | `FIXED` |
| `Y16` | `TMDS_Data_p_0[2]` | `IO_L7P_T1_34` | `OUTPUT` | `TMDS_33` | — | — | `FP_3.3_50` | `FIXED` |
| `Y17` | `TMDS_Data_n_0[2]` | `IO_L7N_T1_34` | `OUTPUT` | `TMDS_33` | — | — | `FP_3.3_50` | `FIXED` |

> **Hardware Note:** `clk_50MHz` (`U18`) connects to a dedicated **MRCC** (Multi-Region Clock-Capable) pin — ideal for driving `clk_wiz_0` with minimal skew and jitter.

---

## 3. Post-Route Static Timing Analysis (`reports/hdmi_timing.txt`)

- **Tool:** Vivado v.2020.1 (win64) Build 2902540
- **Device:** `7z020-clg400` Speed Grade `-2` (`PRODUCTION 1.12`)
- **Multi-Corner Analysis:** Enabled | **Pessimism Removal:** Enabled

| Check | Worst Slack | Total Slack | Failing Endpoints | Total Endpoints | Margin |
| --- | :---: | :---: | :---: | :---: | :---: |
| **Setup** (`WNS` / `TNS`) | **`+35.907 ns`** | `0.000 ns` | `0` | `176` | **90.4%** of 39.716 ns pixel period |
| **Hold** (`WHS` / `THS`) | **`+0.121 ns`** | `0.000 ns` | `0` | `176` | Clean positive hold margin |
| **Pulse Width** (`WPWS` / `TPWS`) | **`+6.351 ns`** | `0.000 ns` | `0` | `127` | Healthy clock duty-cycle margin |

---

## 4. Design Rule Check Summary (`reports/hdmi_drc.txt`)

- **Design State:** Fully Routed
- **Ruledeck:** Default
- **Errors:** **`0`**
- **Warnings:** **`1`**
  - `ZPS7-1`: *"PS7 block required — The PS7 cell must be used in this Zynq design in order to enable correct default configuration."* Expected on pure-PL designs programmed over JTAG without booting the ARM Cortex-A9 PS.
