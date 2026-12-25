# Zynq-7020 HDMI 640×480 Display & Interactive Key Control

[![License](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

**English** | [نسخه فارسی (`README.fa.md`)](README.fa.md)

## Overview

Hardware-verified 640×480@60Hz HDMI display pipeline on Xilinx Zynq-7020 (`xc7z020clg400-2`) featuring 4-key debouncing, single/double-click detection, 1×/2×/4× zoom & pan (`View_Control.v`), a 1-bit × 307,200 (37.5 KiB) BRAM image ROM, Python `.coe/.mem` generators, and live Vivado TCL scripts.

**Technologies:** Verilog, SystemVerilog, Vivado 2020.1, Zynq-7020, Python, TCL
## Verified Post-Route Results (`reports/`)

| Metric | Value | Failing / Total Endpoints | Status |
| --- | :---: | :---: | :---: |
| **WNS** | `+35.907 ns` | `0 / 176` | PASS |
| **TNS** | `0.000 ns` | `0 / 176` | PASS |
| **WHS** | `+0.121 ns` | `0 / 176` | PASS |
| **WPWS** | `+6.351 ns` | `0 / 127` | PASS |
| **DRC** | `0 Errors`, `1 Warning (ZPS7-1)` | — | PASS |

| Hardware Output | Binary Source Image |
| :---: | :---: |
| ![Hardware Output](reports/hardware_output_screenshot.png) | ![BW Image](assets/image_bw_640x480.png) |

| Camera Expected Edges | Debug Expected Edges |
| :---: | :---: |
| ![Camera](assets/camera_expected_edges.png) | ![Debug](assets/debug_expected_edges.png) |

> **Note:** Digilent `rgb2dvi` IP is not bundled here due to third-party licensing.

## Author

**MohammadSadegh Ghasemi** — Isfahan University of Technology (IUT)  
GitHub: [`@mohammas3983`](https://github.com/mohammas3983)
