# ⚡ Spectral CNN Layer Hardware Accelerator (Version 2.0)

Welcome to the **Spectral CNN Layer Hardware Accelerator v2.0**!  
This repository contains a fully pipelined Verilog implementation of a **Spectral Convolutional Neural Network (CNN) Layer**, performing convolution in the frequency domain:

**FFT → EWM (Element-Wise Multiplication) → Activation → Output Storage**

The design includes complete memory management for input, filter weights, and final outputs. ⚙️🧠

---

## 🧩 Key Design Specifications

| Parameter | Value | Description |
|----------|--------|-------------|
| **Input Size** | 4×4 (16 real values) | Size of input data matrix |
| **Number of Filters** | 6 | Each filter is complex-valued |
| **FFT / Kernel Data Width** | 16-bit | Fixed-point width for FFT and kernel memory |
| **EWM / Output Data Width** | 32-bit | Precision for EWM outputs and final layer data |
| **Total Output Size** | 96 complex results | 16 results per filter × 6 filters |
| **Complex Multiplier Latency** | 3 cycles | Pipelined complex multiplier |

---

## 🏗️ System Architecture Overview

The entire layer is orchestrated by a **central Control Unit (FSM)**, which manages loading inputs, executing the FFT, performing EWM computations, applying activation, and storing final outputs.

---

## 🧱 1. Top-Level Integration (`spectral_cnn_layer.v`)

The top module integrates all computational and memory blocks and provides the system interface.

### 🔹 Memory Integration (Three SRAM Blocks)

| Memory | Purpose | Size |
|--------|----------|-------|
| **FFT SRAM** | Stores 4×4 FFT complex results | 16 locations × 32-bit |
| **KERNEL SRAM** | Stores 96 complex filter values | 96 locations × 32-bit |
| **OUTPUT SRAM** | Stores 96 final activated results | 96 locations × 64-bit (32R + 32I) |

### 🔹 Address Arbitration
The top module includes an arbitration mechanism that ensures:
- Normal operation uses the SRAMs for computation  
- **Output Readback Interface** gets priority when enabled  

---

## 🧠 2. Control Unit (`control_unit.v`)

The Control Unit manages all sequencing using an FSM:

- **Kernel Loading**  
  Loads all 6 filters (complex numbers) into KERNEL SRAM.

- **Input Sequencing (`FFT_PROVIDE_IN0–IN3`)**  
  Sends the 16 real input values to the FFT block over **4 cycles**.

- **FFT Result Storage (`FFT_STORE_CTRL`)**  
  Writes all **16 complex FFT outputs** into FFT SRAM  
  → **32 write operations** (Real + Imag each).

- **Activation Pipeline**  
  Receives 32-bit EWM results, latches them, passes them through `activation_block_32b`.

- **Output Storage (`OUTPUT_STORE_CTRL`)**  
  Writes all **96 activated complex results** into OUTPUT SRAM  
  → **192 cycles** (Real + Imag).

---

## ⚙️ 3. Calculation Engine: EWM Block (`ewm_block.v`)

The Element-Wise Multiplication block performs the inner convolution loop.

### 🔸 Key Functions
- **FSM-based sequencing** of reads from FFT SRAM and KERNEL SRAM  
- **Complex multiplication** using the pipelined:  
  `fixed_point_complex_multiplier_16b_32b_out.v`
- **Index tracking:**  
  - `element_idx` → 0 to 15  
  - `kernel_idx` → 0 to 5  
- Performs **96 total multiplications**
- Signals completion via `ewm_overall_done`

---

## 🔧 4. Optimized Components

| Component | File | Function |
|----------|------|----------|
| **FFT Engine** | `fft_4x4_2d.v` | Performs 2D FFT using row-column decomposition |
| **FFT Submodules** | `fft_4point_1.v`, `fft_4point_2.v` | Process real and complex inputs respectively |
| **Complex Multiplier** | `fixed_point_complex_multiplier_16b_32b_out.v` | 3-cycle pipelined complex multiplier |
| **Activation Unit** | `activation_block_32b.v` | ReLU: passes positive values, clamps negatives to 0 |

---

## 📊 Results

(Add timing diagrams, waveforms, synthesis reports, power analysis, etc.)


