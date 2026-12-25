<div dir="rtl">

# نمایش تصویر HDMI 640×480 با کنترل تعاملی کلیدها روی Zynq-7020

[![License](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

**فارسی** | [English Version (`README.md`)](README.md)

## معرفی

پایپ‌لاین سخت‌افزاری نمایش تصویر ۶۴۰×۴۸۰ روی HDMI با تراشه Zynq-7020 (`xc7z020clg400-2`) شامل رفع نویز ۴ کلید (`Key_Debounce.v`)، تشخیص تک/دبل‌کلیک (`Key_Click.v`)، بزرگ‌نمایی و جابه‌جایی تصویر (`View_Control.v`)، حافظه ROM تصویری در Block RAM (۳۷٫۵ KiB)، اسکریپت‌های Python تولید `.coe/.mem` و اسکریپت‌های TCL زندهٔ Vivado.

**فناوری‌ها:** Verilog, SystemVerilog, Vivado 2020.1, Zynq-7020, Python, TCL
## نتایج واقعی تایمینگ و DRC (`reports/`)

| شاخص | مقدار | مسیرهای ناموفق / کل | وضعیت |
| --- | :---: | :---: | :---: |
| **WNS** | `+35.907 ns` | `0 / 176` | ✅ قبول |
| **TNS** | `0.000 ns` | `0 / 176` | ✅ قبول |
| **WHS** | `+0.121 ns` | `0 / 176` | ✅ قبول |
| **WPWS** | `+6.351 ns` | `0 / 127` | ✅ قبول |
| **DRC** | `0 خطا`، `1 هشدار (ZPS7-1)` | — | ✅ قبول |

| خروجی واقعی سخت‌افزار | تصویر باینری مرجع |
| :---: | :---: |
| ![خروجی سخت‌افزار](reports/hardware_output_screenshot.png) | ![تصویر باینری](assets/image_bw_640x480.png) |

## نویسنده

**محمدصادق قاسمی** — دانشگاه صنعتی اصفهان | گیت‌هاب: [`@mohammas3983`](https://github.com/mohammas3983)

</div>
