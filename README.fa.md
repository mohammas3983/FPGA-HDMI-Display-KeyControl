<div dir="rtl">

<div align="center">
  <img src="docs/banner.svg" alt="بنر پروژه نمایش HDMI 640x480 روی Zynq-7020" width="100%" />

  <br/><br/>

  [![Vivado](https://img.shields.io/badge/Xilinx%20Vivado-2020.1%20Win64-E01E5A?style=for-the-badge&logo=xilinx&logoColor=white)](#شروع-سریع-و-شبیه‌سازی)
  [![Device](https://img.shields.io/badge/Target-xc7z020clg400--2-2EA44F?style=for-the-badge)](#پین‌آوت-و-قیود-سخت‌افزاری-alinx-ax7z020)
  [![WNS](https://img.shields.io/badge/WNS-%2B35.907%20ns-00C853?style=for-the-badge)](#نتایج-واقعی-تایمینگ-کلاک-و-drc)
  [![DRC](https://img.shields.io/badge/DRC%20Errors-0-38BDF8?style=for-the-badge)](#نتایج-واقعی-تایمینگ-کلاک-و-drc)
  [![License](https://img.shields.io/badge/License-MIT-6366F1?style=for-the-badge)](LICENSE)

  <p><strong>فارسی</strong> | <a href="README.md">English Documentation</a></p>
  <p>📚 <strong>مستندات تکمیلی عمیق:</strong> <a href="docs/RTL_DEEP_DIVE.md">بررسی خط‌به‌خط RTL</a> • <a href="docs/VERIFICATION_AND_REPORTS.md">ماتریس ۱۴ تست خودکار و گزارش کامل پین‌های Bank 34</a></p>
</div>

---

## فهرست مطالب

1. [معرفی پروژه](#معرفی-پروژه)
2. [معماری سخت‌افزاری سیستم](#معماری-سخت‌افزاری-سیستم)
3. [لبهٔ‌یابی بلادرنگ سخت‌افزاری و نقشه حافظه BRAM](#لبهٔ‌یابی-بلادرنگ-سخت‌افزاری-و-نقشه-حافظه-bram)
4. [سیستم کنترل تعاملی ۴ کلید](#سیستم-کنترل-تعاملی-۴-کلید)
5. [مرجع کامل ماژول‌های RTL](#مرجع-کامل-ماژول‌های-rtl)
6. [مشخصات زمان‌بندی تصویر 640×480 @ 60 Hz](#مشخصات-زمان‌بندی-تصویر-640480--60-hz)
7. [پین‌آوت و قیود سخت‌افزاری (ALINX AX7Z020)](#پین‌آوت-و-قیود-سخت‌افزاری-alinx-ax7z020)
8. [نتایج واقعی تایمینگ، کلاک و DRC](#نتایج-واقعی-تایمینگ-کلاک-و-drc)
9. [خروجی‌های واقعی سخت‌افزار و تصاویر مرجع](#خروجی‌های-واقعی-سخت‌افزار-و-تصاویر-مرجع)
10. [اسکریپت‌های Python و اتوماسیون TCL](#اسکریپت‌های-python-و-اتوماسیون-tcl)
11. [شروع سریع و شبیه‌سازی](#شروع-سریع-و-شبیه‌سازی)
12. [ساختار مخزن](#ساختار-مخزن)

---

## معرفی پروژه

این مخزن یک **پایپ‌لاین کامل و راستی‌آزمایی‌شده روی سخت‌افزار واقعی** برای نمایش تصویر **۶۴۰×۴۸۰ با نرخ ۶۰ هرتز روی HDMI** روی تراشه **Xilinx Zynq-7020 (`xc7z020clg400-2`)** و برد **ALINX AX7Z020** در محیط **Vivado 2020.1** است.

ویژگی‌های کلیدی:
- ذخیرهٔ تصویر باینری `640×480` درون **Block RAM** با حجم تنها **۳۷٫۵ KiB** (`307,200 × 1-bit`).
- **لبه‌یابی بلادرنگ سخت‌افزاری** با بافر یک‌خطی ۶۴۰ بیتی و عملگر **XOR** افقی و عمودی — بدون نیاز به ضرب‌کننده یا فریم‌بافر اضافی.
- **کنترل تعاملی ۴ کلید فیزیکی** با سنکرون‌ساز دو‌طبقهٔ `ASYNC_REG`، رفع نویز (`~20 ms`)، تشخیص تک‌کلیک و دبل‌کلیک (`~300 ms`)، زوم مرکزگرا (`1×`، `2×`، `4×`) و حرکت در صفحه (`32 px`).
- **تولید خودکار فایل‌های `.coe` و `.mem`** با اسکریپت‌های Python و اتوماسیون زندهٔ Vivado با اسکریپت‌های TCL.
- **تأیید کامل تایمینگ پس از Route:** `WNS = +35.907 ns`، `WHS = +0.121 ns` و **`0` خطای DRC**.

---

## معماری سخت‌افزاری سیستم

<div align="center">
  <img src="docs/architecture.svg" alt="دیاگرام معماری سخت‌افزاری HDMI روی Zynq-7020" width="100%" />
</div>

---

## لبهٔ‌یابی بلادرنگ سخت‌افزاری و نقشه حافظه BRAM

| پارامتر | مقدار | توضیح / محاسبه |
| --- | :---: | --- |
| **وضوح تصویر** | `640 × 480` | استاندارد VGA / 480p |
| **عمق حافظه** | `307,200` خانه | `640 × 480` |
| **عرض داده** | `1 بیت` | `1` = سفید، `0` = سیاه |
| **عرض آدرس** | `19 بیت` | `0` تا `307,199` |
| **حجم کل** | **`37.5 KiB`** | `307,200 bits = 38,400 bytes` |
| **ترتیب آدرس‌دهی** | Row-Major | `pixel_addr = y × 640 + x` |

در فاز اسکن اولیه، هر پیکسل با همسایهٔ چپ (`left_pixel`) و همسایهٔ بالا (`line_buffer[x_d]`) XOR می‌شود:

<div dir="ltr">

```verilog
wire edge_pixel = ((x_d != 0) && (pixel_data ^ left_pixel)) |
                  ((y_d != 0) && (pixel_data ^ line_buffer[x_d]));
```

</div>

---

## سیستم کنترل تعاملی ۴ کلید

| پورت | پایه FPGA | تک‌کلیک | دبل‌کلیک |
| --- | :---: | :---: | :---: |
| `keys_n[0]` | `M15` | حرکت به **راست** (`offset_x += 32`) | حرکت به **بالا** (`offset_y -= 32`) |
| `keys_n[1]` | `M14` | حرکت به **چپ** (`offset_x -= 32`) | حرکت به **پایین** (`offset_y += 32`) |
| `keys_n[2]` | `L17` | **بزرگ‌نمایی** (`1× → 2× → 4×`) | — |
| `keys_n[3]` | `L16` | **کوچک‌نمایی** (`4× → 2× → 1×`) | — |

| `zoom[1:0]` | بزرگ‌نمایی | ابعاد پنجره دید | محدوده `offset_x` | محدوده `offset_y` |
| :---: | :---: | :---: | :---: | :---: |
| `2'd0` | **1×** | `640 × 480` | `0` | `0` |
| `2'd1` | **2×** | `320 × 240` | `0 .. 320` | `0 .. 240` |
| `2'd2` | **4×** | `160 × 120` | `0 .. 480` | `0 .. 360` |

- **زمان رفع نویز (Debounce):** `DEBOUNCE_N = 503,571` سیکل در `25.179 MHz` ≈ **`20 ms`**
- **پنجرهٔ تشخیص دبل‌کلیک:** `CLICK_N = 7,553,571` سیکل ≈ **`300 ms`**

---

## مرجع کامل ماژول‌های RTL

| نام ماژول | فایل | نقش اصلی |
| --- | --- | --- |
| `VGA_Image_640x480` | `rtl/VGA_Image_640x480.v` | ماژول اصلی تصویر، اسکن ROM، لبه‌یاب XOR با بافر یک‌خطی، اعمال زوم/پن و تولید سنک |
| `View_Control` | `rtl/View_Control.v` | کنترل‌گر پنجره دید با ۴ نمونه `Key_Debounce` و ۲ نمونه `Key_Click` |
| `Key_Debounce` | `rtl/Key_Debounce.v` | سنکرون‌ساز دو‌طبقه `ASYNC_REG` + شمارنده پایدارسازی و پالس تک‌سیکل |
| `Key_Click` | `rtl/Key_Click.v` | ماشین حالت تشخیص تک‌کلیک و دبل‌کلیک |
| `VGA_Sync` | `rtl/VGA_Sync.v` | ماژول مستقل تولید سیگنال‌های `hsync`، `vsync` و `video_on` |

---

## مشخصات زمان‌بندی تصویر 640×480 @ 60 Hz

| محور | ناحیه فعال | Front Porch | Sync Pulse | Back Porch | کل | قطبیت |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| **افقی** | `640` | `16` | `96` | `48` | **`800`** | Active-Low |
| **عمودی** | `480` | `10` | `2` | `33` | **`525`** | Active-Low |

---

## پین‌آوت و قیود سخت‌افزاری (ALINX AX7Z020)

| سیگنال | پایه FPGA | استاندارد I/O | توضیحات |
| --- | :---: | :---: | --- |
| `clk_50MHz` | `U18` | `LVCMOS33` | اسیلاتور `50 MHz` (دوره `20.000 ns`) |
| `oen_0` | `V16` | `LVCMOS33` | فعال‌ساز خروجی HDMI (`DRIVE 12`) |
| `TMDS_Clk_p_0 / _n_0` | `U13 / V13` | `TMDS_33` | کلاک تفاضلی HDMI |
| `TMDS_Data_p_0[0] / _n_0[0]` | `W14 / Y14` | `TMDS_33` | کانال داده ۰ |
| `TMDS_Data_p_0[1] / _n_0[1]` | `Y18 / Y19` | `TMDS_33` | کانال داده ۱ |
| `TMDS_Data_p_0[2] / _n_0[2]` | `Y16 / Y17` | `TMDS_33` | کانال داده ۲ |
| `keys_n[0..3]` | `M15, M14, L17, L16` | `LVCMOS33` | کلیدهای کاربر با `PULLUP true` |

---

## نتایج واقعی تایمینگ، کلاک و DRC

| شاخص | مقدار | مسیرهای ناموفق / کل | وضعیت |
| --- | :---: | :---: | :---: |
| **WNS (Setup)** | **`+35.907 ns`** | `0 / 176` | ✅ قبول |
| **TNS (Setup)** | **`0.000 ns`** | `0 / 176` | ✅ قبول |
| **WHS (Hold)** | **`+0.121 ns`** | `0 / 176` | ✅ قبول |
| **THS (Hold)** | **`0.000 ns`** | `0 / 176` | ✅ قبول |
| **WPWS (Pulse Width)** | **`+6.351 ns`** | `0 / 127` | ✅ قبول |
| **DRC** | **`0` خطا**، `1` هشدار (`ZPS7-1`) | — | ✅ قبول |

- `clk_50MHz`: `50.000 MHz` (`20.000 ns`)
- `clk_out1` (Pixel): `25.179 MHz` (`39.716 ns`)
- `clk_out2` / `SerialClk` (TMDS 5×): `125.897 MHz` (`7.943 ns`)

---

## خروجی‌های واقعی سخت‌افزار و تصاویر مرجع

| خروجی واقعی سخت‌افزار | تصویر باینری مرجع ۶۴۰×۴۸۰ |
| :---: | :---: |
| ![خروجی سخت‌افزار](reports/hardware_output_screenshot.png) | ![تصویر باینری](assets/image_bw_640x480.png) |

| نقشه لبه مورد انتظار دوربین | الگوی تست دیباگ |
| :---: | :---: |
| ![دوربین](assets/camera_expected_edges.png) | ![دیباگ](assets/debug_expected_edges.png) |

---

## اسکریپت‌های Python و اتوماسیون TCL

- `scripts/build_image.py` — تبدیل تصویر ورودی به `.png`، `.coe` و `.mem` یک‌بیتی
- `scripts/build_camera_image.py` — تولید تصویر تست دوربین و نقشه لبه مورد انتظار
- `scripts/build_debug_image.py` — تولید الگوی مصنوعی برای راه‌اندازی و دیباگ
- `scripts/install_keys_live.tcl`، `program_keys_live.tcl`، `vivado_live_bridge.tcl`، `vivado_monitor.tcl` — اتوماسیون اتصال کلیدها، پروگرم کردن و مانیتورینگ زنده در Vivado

---

## شروع سریع و شبیه‌سازی

1. پروژه RTL جدید در **Vivado 2020.1+** برای تراشه `xc7z020clg400-2` بسازید.
2. فایل‌های `rtl/` را به **Design Sources**، فایل‌های `sim/` را به **Simulation Sources** و فایل‌های `constraints/` را به **Constraints** اضافه کنید.
3. یک `Block Memory Generator` از نوع Single Port ROM با اندازه **`1-bit × 307,200`** بسازید و فایل `assets/image_bw_640x480.coe` را در آن بارگذاری کنید.
4. هسته‌های `clk_wiz_0` و `rgb2dvi_0` (از Digilent — به‌دلیل لایسنس شخص ثالث داخل مخزن نیست) را متصل کنید و شبیه‌سازی یا سنتز را اجرا کنید.

---

## ساختار مخزن

<div dir="ltr">

```text
FPGA-HDMI-Display-KeyControl/
├── docs/          # banner.svg & architecture.svg
├── rtl/           # VGA_Image_640x480, View_Control, Key_Debounce, Key_Click, VGA_Sync
├── sim/           # tb_VGA_Image_640x480.v & tb_keys.sv
├── constraints/   # const.xdc & keys.xdc
├── scripts/       # Python .coe builders & Vivado TCL scripts
├── assets/        # .coe, .mem & reference PNG images
└── reports/       # hdmi_timing.txt, hdmi_clocks.txt, hdmi_drc.txt, hardware screenshot
```

</div>

---

<div align="center">
  <strong>محمدصادق قاسمی</strong> — دانشگاه صنعتی اصفهان | گیت‌هاب: <a href="https://github.com/mohammas3983">@mohammas3983</a>
</div>

</div>
