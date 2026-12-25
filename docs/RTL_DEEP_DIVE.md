# Complete RTL Deep Dive & Module Reference

<p><a href="../README.md">← Back to Main README</a> | <a href="../README.fa.md">نسخه فارسی</a></p>

This document walks through **every single line of engineering logic** inside `FPGA-HDMI-Display-KeyControl`, explaining **why** each register, synchronizer, FSM state, and arithmetic bound was chosen.

---

## 1. `Key_Debounce.v` — Metastability-Hardened Debouncer

**File:** `rtl/Key_Debounce.v` (23 lines)  
**Default Parameter:** `N = 503,571` (`20.0 ms` at `25.179 MHz` pixel clock)

### Why a 2-FF `ASYNC_REG` Synchronizer Is Mandatory
Mechanical push-buttons are asynchronous to the FPGA clock domain. Sampling a raw button directly into combinational logic causes **metastability**, where a flip-flop output lingers between logic `0` and `1` and corrupts downstream FSM states. Marking both shift flip-flops with `(* ASYNC_REG = "TRUE" *)` instructs Vivado to:
1. Place `key_ff1` and `key_ff2` inside the **same SLICE** to minimize routing delay, maximizing Mean Time Between Failures (MTBF).
2. Exclude them from shift-register (`SRL`) extraction optimizations.

### Counter Sizing Formula
```verilog
reg [(N > 1 ? $clog2(N) : 1) - 1 : 0] counter;
```
- For hardware (`N = 503,571`): `⌈log₂(503,571)⌉ = 19 bits` (`0 .. 524,287`).
- For simulation (`N = 4` in `tb_keys.sv`): `⌈log₂(4)⌉ = 2 bits` (`0 .. 3`).
- Edge guard (`N > 1 ? ... : 1`) prevents a zero-width illegal range if `N == 1`.

### Pulse Generation Logic
- On reset (`rst == 1`): `key_ff1`, `key_ff2`, and `key_stable` initialize to `1'b1` (matching **active-low pull-up** hardware!).
- Whenever `key_ff2 == key_stable`, the bounce counter clears immediately to `0`.
- Only after `N` **consecutive identical samples** does `key_stable` update.
- If the newly accepted stable state is `0` (pressed), `press` asserts for **exactly one clock cycle**. Holding the button down **never** emits repeated presses.

---

## 2. `Key_Click.v` — Single-Click vs. Double-Click FSM

**File:** `rtl/Key_Click.v` (30 lines)  
**Default Parameter:** `N = 7,553,571` (`300.0 ms` at `25.179 MHz` pixel clock)

### State Diagram
```mermaid
stateDiagram-v2
    [*] --> IDLE : rst = 1 (waiting = 0)
    IDLE --> WAIT_SECOND : press == 1 / counter <= 0
    WAIT_SECOND --> IDLE : press == 1 / double_click <= 1 (1 cycle)
    WAIT_SECOND --> IDLE : counter == N-1 / single_click <= 1 (1 cycle)
    WAIT_SECOND --> WAIT_SECOND : else / counter <= counter + 1
```

### Trade-Offs
- **Zero ambiguity:** A double click emits **only** `double_click` — never a spurious `single_click` followed by a `double_click`.
- **Single-click latency:** A single pan press (`Right` or `Left`) waits up to `300 ms` (`N` cycles) to confirm no second click arrives.
- **No accidental triple-click chaining:** Returning straight to `IDLE` after `double_click` keeps behavior deterministic.

---

## 3. `View_Control.v` — Centered Multi-Level Zoom & Clamped Panning

**File:** `rtl/View_Control.v` (50 lines)

### Architecture
- Instantiates **4× `Key_Debounce`** via a `generate` loop (`keys[0..3]`).
- Instantiates **2× `Key_Click`**:
  - `k1` on `press[0]` (`M15`): single-click → `right_evt`, double-click → `up_evt`
  - `k2` on `press[1]` (`M14`): single-click → `left_evt`, double-click → `down_evt`
- Direct single-press bindings:
  - `press[2]` (`L17`): **Zoom In** (`zoom < 2`)
  - `press[3]` (`L16`): **Zoom Out** (`zoom > 0`)

### Centered Zoom Re-Anchoring Equations
Let the current viewport width/height be:
```text
old_w = 640 >> zoom       old_h = 480 >> zoom
new_w = 640 >> next_zoom  new_h = 480 >> next_zoom
```
When zoom changes (`next_zoom != zoom`), the top-left origin shifts by half the size difference:
```text
nx = offset_x + (old_w - new_w) / 2
ny = offset_y + (old_h - new_h) / 2
```
Example transitions tested in `tb_keys.sv`:
- `1× (640×480, offset 0,0)` → Zoom In → `2× (320×240, offset 160,120)`
- `2× (320×240, offset 160,120)` → Zoom In → `4× (160×120, offset 240,180)`
- Zoom In again at `4×` → clamped safely at `(2, 240, 180)`!

### Boundary Clamping
```verilog
if (nx < 0) nx = 0;
else if (nx > 640 - new_w) nx = 640 - new_w;
if (ny < 0) ny = 0;
else if (ny > 480 - new_h) ny = 480 - new_h;
```
Prevents out-of-bounds ROM addressing at all zoom levels and pan positions.

---

## 4. `VGA_Image_640x480.v` — Streaming Edge Detector & Frame-Synced Renderer

**File:** `rtl/VGA_Image_640x480.v` (89 lines)

### Phase 1: Power-Up Edge-Extraction Scan (`307,200` clock cycles)
At `25.179 MHz`, scanning all `307,200` pixels takes only:
```text
307,200 / 25,179,000 Hz = 12.2 ms
```
(Less than **one single 60 Hz video frame** of `16.67 ms`!)

During this scan:
1. `pixel_addr` sweeps sequentially from `0` to `307,199`.
2. `addr_d`, `x_d`, `y_d`, and `valid_d` align with the **1-cycle synchronous read latency** of Xilinx Block Memory Generator.
3. Each returned pixel `pixel_data` is XOR'd against:
   - `left_pixel` (previous pixel on same row, gated by `x_d != 0`)
   - `line_buffer[x_d]` (same column on previous row, gated by `y_d != 0`)
4. `left_pixel` and `line_buffer[x_d]` update immediately in the same cycle.
5. On pixel `307,199`, `ready <= 1`.

### Phase 2: Tear-Free Rendering & Frame-Boundary Latching
To prevent **screen tearing** (half the frame drawn at `1×` and half at `2×`), zoom and pan values are latched into `render_zoom`, `render_x`, and `render_y` **only on vertical frame boundaries**.

---

## 5. `VGA_Sync.v` — Standalone 640×480 @ 60 Hz Generator

**File:** `rtl/VGA_Sync.v` (119 lines)

Provides a clean, reusable video timing core with:
- Exact VESA/Industry `640×480 @ 60 Hz` parameters (`H_TOTAL = 800`, `V_TOTAL = 525`).
- Active-low `hsync` (`656 ≤ h_count < 752`) and `vsync` (`490 ≤ v_count < 492`).
- Optional `SHOW_BARS = 1'b1` mode for rapid bring-up verification before connecting BRAM.

---

## 6. Python Asset Pipeline (`scripts/build_image.py`)

Generates deterministic **1-bit Floyd-Steinberg dithered** landscape artwork (`640×480`):
1. Synthesizes an 8-bit grayscale scene (sky gradient, clouds, sun, layered mountain ridges, snow caps, lake reflections, pine tree silhouettes, river valley, and monospace label `ZYNQ / HDMI`).
2. Applies `Image.Dither.FLOYDSTEINBERG` to convert 8-bit grayscale to pure 1-bit monochrome (`1 = white`, `0 = black`).
3. Writes three synchronized artifacts:
   - `image_bw_640x480.png` (visual inspection)
   - `image_bw_640x480.coe` (Xilinx Block Memory Generator radix-2 vector)
   - `image_bw_640x480.mem` (Verilog `$readmemb` simulation file)
