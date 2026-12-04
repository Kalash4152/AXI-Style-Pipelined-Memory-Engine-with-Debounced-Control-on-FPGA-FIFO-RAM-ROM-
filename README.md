# AXI-Style Pipelined Memory Engine on FPGA

## ASIC layout at 100 MHz

LibreLane 3.0.17 routed the `pipeline_top` core using the sky130A high-density standard-cell library. [Final GDSII](ASIC_PORT/final/gds/pipeline_top.gds) · [Build report](ASIC_PORT/STATUS.md)

![Final routed layout of the depth-8 memory engine core, 109.845 by 120.565 micrometres](ASIC_PORT/final/render/pipeline_top.png)

### Implementation and verification results

| Measurement | Result |
|---|---|
| Layout dimensions | 109.845 × 120.565 µm |
| Standard cells | 664 total, including 81 sequential cells |
| Clock closure | 100 MHz (10 ns) across 9 extracted corners |
| Worst setup slack | +1.071 ns |
| Worst hold slack | +0.097 ns |
| Total negative slack | 0 ns for setup and hold at every corner |
| Physical verification | 0 routing, Magic and KLayout DRC violations. 0 antenna violations. LVS matched. |
| Routed-netlist simulation | 512 transfers passed under stalls and reset. All 32 directed transfers completed in three clocks with output ready high |
| Arty A7-100T board test | All 32 transfers across two runs passed handshake, latency, data and LED checks |

[Per-corner timing](ASIC_PORT/evidence/signoff-corners.csv) · [Physical signoff](ASIC_PORT/evidence/acceptance.log) · [Simulation logs](ASIC_PORT/evidence) · [Board results](verification/captures/20261204_173643_470/results.txt)

## Board verification revision

The default pipeline uses two eight-word buffers and a registered eight-entry ROM. A word transfers on valid and ready at the rising clock edge. DEPTH is a power of two of at least two. ADDR_WIDTH defaults to log2(DEPTH). DATA_WIDTH must represent every ROM address. Invalid configurations fail simulation at time zero. Assert reset across a rising edge to discard queued data. Transfers are disabled while reset is asserted. ROM entry i contains 10*(i+1), truncated to DATA_WIDTH. The button wrapper holds output ready high. The self-checking testbench separately fills, stalls, resets and drains the core.

## Overview

This project implements a **fully synchronous pipelined memory datapath** on FPGA using:

* FIFO buffer
* Dual-port RAM
* ROM lookup table

The design follows **AXI-style valid/ready handshaking** and includes **robust button conditioning (synchronization + debounce + edge detection)** for reliable real-world input handling.

---

## Architecture

```
SW → Input → FIFO → RAM → ROM → Output → LED
              ↑
           Start (BTN0)
```

* **FIFO**: Buffers incoming data
* **RAM**: Intermediate storage (pipeline stage)
* **ROM**: Lookup table (data transformation)
* **LED**: Displays processed output

---

## Key Features

* Fully pipelined architecture (1 output per cycle after fill)
* AXI-style valid/ready flow control
* Parameterized RTL design
* Debounced and synchronized button inputs
* Clean top-level modular integration
* Synthesized and implemented on **Arty A7 FPGA**

---

## Button Conditioning (Critical Concept)

Raw button inputs are:

* Asynchronous
* Noisy (bounce)

### Solution implemented:

```
Raw Input → 2-FF Synchronizer → Debounce Counter → Edge Detector
```

* **BTN0 (Start)** → Single-cycle pulse
* **BTN1 (Reset)** → Stable level signal

This ensures:

* No metastability
* No multiple triggers
* Deterministic behavior

---

## Operation (How to Run on FPGA)

### Step 1: Reset

Press **BTN1**

* Clears pipeline and output
* LED = 0

### Step 2: Set Input

Use **SW[3:0]**

* Input expanded to 8-bit internally

### Step 3: Start Processing

Press **BTN0**

* Generates 1-cycle pulse
* Data enters pipeline

### Step 4: Observe Output

* After pipeline latency
* LED displays processed value

---

## Example

| Input (SW) | Decimal | Output (LED) |
| ---------- | ------- | ------------ |
| 1010       | 10      | 11101000     |

Output is **ROM lookup result**, not direct mapping.

---

## Timing & Pipeline Behavior

### Pipeline Stages:

1. FIFO
2. RAM
3. ROM

### Characteristics:

* **Latency**: ~3 clock cycles
* **Throughput**: 1 output per cycle (after fill)
* **Clock**: 100 MHz

### Key Timing Insight:

* All logic is synchronous (posedge clk)
* No combinational long paths
* Registered output ensures glitch-free behavior

---

## Design Concepts Demonstrated

* Synchronous FIFO design
* Memory hierarchy (FIFO + RAM + ROM)
* Pipeline architecture
* Valid/ready handshake
* Clock domain safety (synchronization)
* Debouncing real-world inputs
* RTL modular design

---

## File Structure

```
├── fpga_top.v           # Top module (integration)
├── btn_conditioner.v    # Input conditioning (sync + debounce)
├── pipeline_top.v       # Core pipeline
├── fifo.v               # FIFO module
├── ram_dp.v             # Dual-port RAM
├── rom.v                # Lookup table
├── constraints.xdc      # FPGA pin constraints
```

---

## Waveform


<img width="1576" height="615" alt="image" src="https://github.com/user-attachments/assets/0727e012-4abc-4e33-9c93-8ac76e908297" />


---

## FPGA Used

* **Board**: Arty A7-100T
* **Clock**: 100 MHz

---

## Future Improvements

* Add AXI-Stream interface
* Introduce backpressure handling (out_ready control)
* Extend to cache controller / memory hierarchy
* Add testbench with self-checking

---

## Author

Designed as part of VLSI-focused FPGA learning and system design practice.


## Arty A7-100T verification, 4 December 2026

All 32 board transfers passed. Both runs covered switch values 0 through 15 and returned the expected data three clocks after acceptance. The LED bus latched each result. [Board captures](verification/captures/20261204_173643_470) · [Implementation reports](verification/implementation) · [RTL regressions](verification/simulation).

From the repository root, check the saved FPGA traces with Python 3:

```powershell
python verification/check_memory_live.py verification/captures/20261204_173643_470
```

To repeat the experiment, program the board with [the tested bitstream and matching debug probes](verification/programming). With Vivado 2024.1 on PATH, run:

```powershell
& .\verification\run_memory_live.ps1
```

Follow the switch and button prompts. The runner saves a new timestamped capture folder and grades both runs. Supply `-Vivado` with the full path to `vivado.bat` if needed. For a rebuilt image, supply `-ImageDirectory` with the folder containing the matching `.bit` and `.ltx` files. Earlier bring-up captures are under [diagnostics](verification/diagnostics).

To rebuild, source `verification/prepare_vivado.tcl` from a neutral Vivado Tcl console opened in the repository root, then select **Generate Bitstream**.
