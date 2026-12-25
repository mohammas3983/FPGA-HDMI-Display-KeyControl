<div dir="rtl">

<div align="center">
  <img src="docs/banner.svg" alt="نمایش تصویر HDMI 640×480 با کنترل تعاملی کلیدها روی Zynq-7020" width="100%" />
  <br/><br/>
  <a href="#فهرست-کامل-فایل‌ها"><img alt="Files" src="https://img.shields.io/badge/Files-33-34d399?style=for-the-badge" /></a>
  <a href="#مرجع-ماژول‌های-rtl"><img alt="HDL" src="https://img.shields.io/badge/HDL-7-a78bfa?style=for-the-badge" /></a>
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/License-MIT-6366f1?style=for-the-badge" /></a>
  <p><strong>فارسی</strong> | <a href="README.md">English Documentation (مستندات کامل)</a></p>
  <p>📚 <strong>مستندات تکمیلی:</strong> <a href="docs/RTL_DEEP_DIVE.md">بررسی خط‌به‌خط RTL</a> • <a href="docs/VERIFICATION_AND_REPORTS.md">ماتریس ۱۴ تست و پین‌های Bank 34</a></p>
</div>

---

## معرفی جامع پروژه

پایپ‌لاین سخت‌افزاری نمایش تصویر ۶۴۰×۴۸۰ روی HDMI برای تراشه Xilinx Zynq-7020 (`xc7z020clg400-2`) روی برد ALINX AX7Z020 شامل حافظه ROM تصویری ۳۷٫۵ KiB در Block RAM، لبه‌یاب سخت‌افزاری XOR با بافر یک‌خطی، رفع نویز کلیدها با سنکرون‌ساز دو‌طبقه `ASYNC_REG`، تشخیص تک/دبل‌کلیک، زوم مرکزگرا `1×/2×/4×`، تولید فایل `.coe/.mem` با Python و اسکریپت‌های TCL زنده.

تمام جداول ماژول‌ها، پورت‌ها، پارامترها، قیدهای `.xdc`، آمار فایل‌های `.coe/.mem` و هش‌های SHA-256 **مستقیماً از سورس واقعی داخل مخزن استخراج شده‌اند**.

---

## آمار و ساختار مخزن

| شاخص | مقدار |
| --- | :---: |
| **کل فایل‌های تمیز** | `33` |
| **فایل‌های Verilog / SystemVerilog** | `7` |
| **فایل‌های VHDL** | `0` |
| **فایل‌های قید XDC** | `2` |
| **فایل‌های حافظه/ضریب (`.coe/.mem`)** | `2` |
| **اسکریپت‌های Python / TCL / MATLAB** | `7` |
| **گزارش‌های PDF** | `0` |
| **مجموع خطوط کد (HDL + اسکریپت)** | `783` |
| **حجم کل مخزن** | `1730.8 KB` |

## دیاگرام معماری

<div align="center"><img src="docs/architecture.svg" width="100%" /></div>

## تصاویر و خروجی‌های واقعی

| فایل | پیش‌نمایش |
| --- | :---: |
| `assets/camera_expected_edges.png` | ![camera_expected_edges](assets/camera_expected_edges.png) |
| `assets/debug_expected_edges.png` | ![debug_expected_edges](assets/debug_expected_edges.png) |
| `assets/image_bw_640x480.png` | ![image_bw_640x480](assets/image_bw_640x480.png) |
| `reports/hardware_output_screenshot.png` | ![hardware_output_screenshot](reports/hardware_output_screenshot.png) |

---

## مرجع ماژول‌های RTL

### 1. ماژول `Key_Click` — [`rtl/Key_Click.v`](rtl/Key_Click.v) (`30` خط | SHA-256: `63cc98d0`)

| جهت | نوع | عرض | سیگنال |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk, rst, press` |
| `output` | `reg` | `1-bit` | `single_click, double_click` |

### 2. ماژول `Key_Debounce` — [`rtl/Key_Debounce.v`](rtl/Key_Debounce.v) (`23` خط | SHA-256: `73f8b05a`)

| جهت | نوع | عرض | سیگنال |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk, rst, key_in` |
| `output` | `reg` | `1-bit` | `press` |

### 3. ماژول `VGA_Image_640x480` — [`rtl/VGA_Image_640x480.v`](rtl/VGA_Image_640x480.v) (`89` خط | SHA-256: `87bdf27b`)

| جهت | نوع | عرض | سیگنال |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk, LOCKED, pixel_data` |
| `input` | `wire` | `[3:0]` | `keys_n` |
| `output` | `wire` | `[18:0]` | `pixel_addr` |
| `output` | `reg` | `1-bit` | `video_on, hsync, vsync` |
| `output` | `wire` | `[23:0]` | `RGB` |

### 4. ماژول `VGA_Sync` — [`rtl/VGA_Sync.v`](rtl/VGA_Sync.v) (`119` خط | SHA-256: `e01a89ab`)

| جهت | نوع | عرض | سیگنال |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk` |
| `input` | `wire` | `1-bit` | `LOCKED` |
| `output` | `wire` | `1-bit` | `video_on` |
| `output` | `wire` | `1-bit` | `hsync` |
| `output` | `wire` | `1-bit` | `vsync` |
| `output` | `reg` | `[23:0]` | `RGB` |

### 5. ماژول `View_Control` — [`rtl/View_Control.v`](rtl/View_Control.v) (`50` خط | SHA-256: `6ca362b5`)

| جهت | نوع | عرض | سیگنال |
| :---: | :---: | :---: | --- |
| `input` | `wire` | `1-bit` | `clk, rst` |
| `input` | `wire` | `[3:0]` | `keys_n` |
| `output` | `reg` | `[1:0]` | `zoom` |
| `output` | `reg` | `[9:0]` | `offset_x, offset_y` |

### 6. ماژول `tb_keys` — [`sim/tb_keys.sv`](sim/tb_keys.sv) (`71` خط | SHA-256: `ba335c2f`)

### 7. ماژول `tb_VGA_Image_640x480` — [`sim/tb_VGA_Image_640x480.v`](sim/tb_VGA_Image_640x480.v) (`29` خط | SHA-256: `5e1e2b10`)

---

## فهرست کامل فایل‌ها

| # | مسیر فایل | نوع | حجم | SHA-256 |
| :---: | --- | :---: | :---: | :---: |
| 1 | [`.gitignore`](.gitignore) | `—` | `0.5 KB` | `bad346e4` |
| 2 | [`assets/camera_expected_edges.png`](assets/camera_expected_edges.png) | `.png` | `6.2 KB` | `6d861b47` |
| 3 | [`assets/debug_expected_edges.png`](assets/debug_expected_edges.png) | `.png` | `2.4 KB` | `61a1db5a` |
| 4 | [`assets/image_bw_640x480.coe`](assets/image_bw_640x480.coe) | `.coe` | `900.1 KB` | `0e96a90b` |
| 5 | [`assets/image_bw_640x480.mem`](assets/image_bw_640x480.mem) | `.mem` | `600.0 KB` | `d3be77aa` |
| 6 | [`assets/image_bw_640x480.png`](assets/image_bw_640x480.png) | `.png` | `5.2 KB` | `629526fa` |
| 7 | [`constraints/const.xdc`](constraints/const.xdc) | `.xdc` | `1.4 KB` | `447fce34` |
| 8 | [`constraints/keys.xdc`](constraints/keys.xdc) | `.xdc` | `0.4 KB` | `3d4b1807` |
| 9 | [`docs/architecture.svg`](docs/architecture.svg) | `.svg` | `5.9 KB` | `2e38201d` |
| 10 | [`docs/banner.svg`](docs/banner.svg) | `.svg` | `4.3 KB` | `993d825a` |
| 11 | [`docs/RTL_DEEP_DIVE.md`](docs/RTL_DEEP_DIVE.md) | `.md` | `6.4 KB` | `dc572543` |
| 12 | [`docs/VERIFICATION_AND_REPORTS.md`](docs/VERIFICATION_AND_REPORTS.md) | `.md` | `5.3 KB` | `f3118051` |
| 13 | [`LICENSE`](LICENSE) | `—` | `1.1 KB` | `866df8cf` |
| 14 | [`ORIGINAL_NOTES_FA.txt`](ORIGINAL_NOTES_FA.txt) | `.txt` | `3.4 KB` | `ac6bed7a` |
| 15 | [`reports/hardware_output_screenshot.png`](reports/hardware_output_screenshot.png) | `.png` | `5.2 KB` | `aa8fa192` |
| 16 | [`reports/hdmi_clocks.txt`](reports/hdmi_clocks.txt) | `.txt` | `2.9 KB` | `e4a0764d` |
| 17 | [`reports/hdmi_drc.txt`](reports/hdmi_drc.txt) | `.txt` | `1.4 KB` | `7499bb8f` |
| 18 | [`reports/hdmi_pins.txt`](reports/hdmi_pins.txt) | `.txt` | `118.8 KB` | `883942f6` |
| 19 | [`reports/hdmi_timing.txt`](reports/hdmi_timing.txt) | `.txt` | `27.4 KB` | `49656a8c` |
| 20 | [`rtl/Key_Click.v`](rtl/Key_Click.v) | `.v` | `0.8 KB` | `63cc98d0` |
| 21 | [`rtl/Key_Debounce.v`](rtl/Key_Debounce.v) | `.v` | `0.7 KB` | `73f8b05a` |
| 22 | [`rtl/VGA_Image_640x480.v`](rtl/VGA_Image_640x480.v) | `.v` | `3.4 KB` | `87bdf27b` |
| 23 | [`rtl/VGA_Sync.v`](rtl/VGA_Sync.v) | `.v` | `2.9 KB` | `e01a89ab` |
| 24 | [`rtl/View_Control.v`](rtl/View_Control.v) | `.v` | `1.8 KB` | `6ca362b5` |
| 25 | [`scripts/build_camera_image.py`](scripts/build_camera_image.py) | `.py` | `3.6 KB` | `51f3d306` |
| 26 | [`scripts/build_debug_image.py`](scripts/build_debug_image.py) | `.py` | `1.7 KB` | `cd081255` |
| 27 | [`scripts/build_image.py`](scripts/build_image.py) | `.py` | `3.3 KB` | `1b989777` |
| 28 | [`scripts/install_keys_live.tcl`](scripts/install_keys_live.tcl) | `.tcl` | `2.3 KB` | `bb06b4fd` |
| 29 | [`scripts/program_keys_live.tcl`](scripts/program_keys_live.tcl) | `.tcl` | `2.1 KB` | `afabfb9c` |
| 30 | [`scripts/vivado_live_bridge.tcl`](scripts/vivado_live_bridge.tcl) | `.tcl` | `4.4 KB` | `8045b94d` |
| 31 | [`scripts/vivado_monitor.tcl`](scripts/vivado_monitor.tcl) | `.tcl` | `1.8 KB` | `5cdf4464` |
| 32 | [`sim/tb_keys.sv`](sim/tb_keys.sv) | `.sv` | `3.0 KB` | `ba335c2f` |
| 33 | [`sim/tb_VGA_Image_640x480.v`](sim/tb_VGA_Image_640x480.v) | `.v` | `0.8 KB` | `5e1e2b10` |

---

## راهنمای اجرا و عیب‌یابی

- فایل‌های RTL و تست‌بنچ‌ها را در یک پروژه Vivado هدف قرار داده و `Behavioral Simulation` یا `Synthesis → Implementation → Bitstream` را اجرا کنید.
- هشدار `ZPS7-1` در طراحی‌های تمام-PL روی Zynq-7000 طبیعی است و مانع پروگرم کردن از طریق JTAG نیست.
- تمام پوشه‌های بیلد سنگین Vivado و `ipshared/` توسط `.gitignore` حذف شده‌اند.

---

<div align="center"><strong>محمدصادق قاسمی</strong> — دانشگاه صنعتی اصفهان | گیت‌هاب: <a href="https://github.com/mohammas3983">@mohammas3983</a> | لایسنس MIT</div>
</div>