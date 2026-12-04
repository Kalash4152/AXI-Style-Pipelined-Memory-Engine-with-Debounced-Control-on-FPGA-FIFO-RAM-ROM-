# AXI-style streaming FIFO, RAM buffer and ROM lookup — verification record

The FPGA release uses board top `fpga_top` on the Arty A7-100T. The ASIC uses synthesis top `pipeline_top` from RTL revision `c8fce48`. Board runs below were captured on 4 December 2026.

## RTL and board-wrapper simulation

512 ordered RTL transfers at each depth 2, 4, 8 and 16. The routed depth-8 core passed 512 transfers under stalls and reset plus 32 fixed-latency checks. The board-wrapper bench separately exercises switch input, button bounce, LED readout and reset with shortened debounce counters. The following files contain the original bench outputs.

| Simulation | Output |
|---|---|
| board | [Simulation transcript](simulation/board.txt) |
| memory_16 | [Simulation transcript](simulation/memory_16.txt) |
| memory_2 | [Simulation transcript](simulation/memory_2.txt) |
| memory_4 | [Simulation transcript](simulation/memory_4.txt) |
| memory_8 | [Simulation transcript](simulation/memory_8.txt) |

### Replay the simulations

Run these commands from the repository root with Icarus Verilog and vvp on PATH. Each compile replaces the local simulation executable.

```sh
iverilog -g2012 -s tb_pipeline -Ptb_pipeline.D=2 -o sim.vvp rtldesign.v testbench.v
vvp sim.vvp
iverilog -g2012 -s tb_pipeline -Ptb_pipeline.D=4 -o sim.vvp rtldesign.v testbench.v
vvp sim.vvp
iverilog -g2012 -s tb_pipeline -Ptb_pipeline.D=8 -o sim.vvp rtldesign.v testbench.v
vvp sim.vvp
iverilog -g2012 -s tb_pipeline -Ptb_pipeline.D=16 -o sim.vvp rtldesign.v testbench.v
vvp sim.vvp
iverilog -g2012 -s tb_board -o sim.vvp rtldesign.v fpgaTOP.v verification/simulation/tb_board.v
vvp sim.vvp
```

## Earlier FPGA builds and USB UART tests

The initial and later standalone Vivado builds, combined probe builds, available programming logs, reports and bitstreams are preserved in the [FPGA run archive](history/fpga-run-records.zip). Look up each original path and its SHA-256 in the [inventory](history/inventory.csv). Identical files share a ZIP member. The archive also includes the historical combined-probe RTL, constraints and host checker with their original workspace paths.

The shared USB UART probe recorded two reset-separated sequences. For this core, **384 readbacks and six full/reset/stall signature checks** matched the expected values. The two workspace copies of the CSV are byte-identical and count as one acquisition. The CSV records commands, operands, expected values and actual responses. It contains datapath records through the final memory readback. Switch-and-button evidence comes from the ILA sessions below. [Full UART transcript](history/hardware-first.csv)

## Prompted ILA sessions

| Session | Saved CSV waveforms | Outcome |
|---|---:|---|
| [20261204_173443_874](diagnostics/20261204_173443_874) | 0 | Correct 24-bit core discovered. Invalid trigger-property name stopped the script before reset. |
| [20261204_173643_470](captures/20261204_173643_470) | 34 | Two resets and 32 transfers. Every switch value 0–15 produced the expected result three clocks after acceptance with output ready high. |
| [smoke_20261204_172917_678](diagnostics/smoke_20261204_172917_678) | 0 | Debug hub absent at 6 MHz. |
| [smoke_20261204_173016_326](diagnostics/smoke_20261204_173016_326) | 0 | Debug hub absent at 1 MHz with all user chains selected. |
| [smoke_20261204_173540_212](diagnostics/smoke_20261204_173540_212) | 1 | Corrected trigger property. Hardware smoke capture succeeded. |

### Passing runs 1 and 2

Each run begins with BTN1 reset. Each waveform contains 1,024 samples. The corresponding CSV and native Vivado ILA files have matching stems. The saved build hashes identify the bitstream and debug probes used for the session. [Hardware grades](captures/20261204_173643_470/results.txt) · [Build hashes](captures/20261204_173643_470/local-build-hashes.csv)

Set SW3 through SW0 to the requested value. Wait for the prompt, then press BTN0 once. The checker requires one accepted input and one valid output three clocks later, and checks that the LED bus holds the result.

| Switches | Output byte (decimal) | Run 1 / Run 2 |
|---|---:|---|
| 0000 | 10 | [CSV](captures/20261204_173643_470/run1_sw0000.csv) / [CSV](captures/20261204_173643_470/run2_sw0000.csv) |
| 0001 | 20 | [CSV](captures/20261204_173643_470/run1_sw0001.csv) / [CSV](captures/20261204_173643_470/run2_sw0001.csv) |
| 0010 | 30 | [CSV](captures/20261204_173643_470/run1_sw0010.csv) / [CSV](captures/20261204_173643_470/run2_sw0010.csv) |
| 0011 | 40 | [CSV](captures/20261204_173643_470/run1_sw0011.csv) / [CSV](captures/20261204_173643_470/run2_sw0011.csv) |
| 0100 | 50 | [CSV](captures/20261204_173643_470/run1_sw0100.csv) / [CSV](captures/20261204_173643_470/run2_sw0100.csv) |
| 0101 | 60 | [CSV](captures/20261204_173643_470/run1_sw0101.csv) / [CSV](captures/20261204_173643_470/run2_sw0101.csv) |
| 0110 | 70 | [CSV](captures/20261204_173643_470/run1_sw0110.csv) / [CSV](captures/20261204_173643_470/run2_sw0110.csv) |
| 0111 | 80 | [CSV](captures/20261204_173643_470/run1_sw0111.csv) / [CSV](captures/20261204_173643_470/run2_sw0111.csv) |
| 1000 | 10 | [CSV](captures/20261204_173643_470/run1_sw1000.csv) / [CSV](captures/20261204_173643_470/run2_sw1000.csv) |
| 1001 | 20 | [CSV](captures/20261204_173643_470/run1_sw1001.csv) / [CSV](captures/20261204_173643_470/run2_sw1001.csv) |
| 1010 | 30 | [CSV](captures/20261204_173643_470/run1_sw1010.csv) / [CSV](captures/20261204_173643_470/run2_sw1010.csv) |
| 1011 | 40 | [CSV](captures/20261204_173643_470/run1_sw1011.csv) / [CSV](captures/20261204_173643_470/run2_sw1011.csv) |
| 1100 | 50 | [CSV](captures/20261204_173643_470/run1_sw1100.csv) / [CSV](captures/20261204_173643_470/run2_sw1100.csv) |
| 1101 | 60 | [CSV](captures/20261204_173643_470/run1_sw1101.csv) / [CSV](captures/20261204_173643_470/run2_sw1101.csv) |
| 1110 | 70 | [CSV](captures/20261204_173643_470/run1_sw1110.csv) / [CSV](captures/20261204_173643_470/run2_sw1110.csv) |
| 1111 | 80 | [CSV](captures/20261204_173643_470/run1_sw1111.csv) / [CSV](captures/20261204_173643_470/run2_sw1111.csv) |

### Repeat the FPGA checks

From the repository root, replay the checker first. For a fresh capture, program the matching [bitstream and probe map](programming), then run the PowerShell command with Vivado 2024.1 and Python 3 available. Supply `-Vivado` with the full path to `vivado.bat` if needed. The script prints the new timestamped destination. The ILA records the digital signals inside the FPGA.

```powershell
python verification/check_memory_live.py verification/captures/20261204_173643_470
.\verification\run_memory_live.ps1
```

To rebuild the FPGA image, source `verification/prepare_vivado.tcl` in a neutral Vivado console opened at the repo root. Generate the bitstream after implementation. [Timing, utilization, power, routing and DRC reports](implementation)

## RTL-to-GDSII runs

| LibreLane run | Finding and disposition |
|---|---|
| [target10](../ASIC_PORT/evidence/target10-flow.log) | Released depth-8 implementation. Timing, physical checks, stall/reset regression and directed latency passed. |

| Routed-netlist check | Transcript |
|---|---|
| target10-tb_pipeline | [Gate simulation](../ASIC_PORT/evidence/target10-tb_pipeline.log) |
| latency-gls | [Gate simulation](../ASIC_PORT/evidence/latency-gls.log) |

Functional gate simulation checks behavior with the cell models. Extracted static timing analysis checks the 10 ns constraint across nine RC/PVT combinations. [Per-corner setup, hold and electrical limits](../ASIC_PORT/evidence/signoff-corners.csv) · [DRC, LVS and STA reports](../ASIC_PORT/evidence/signoff) · [GDS structure and checksum](../ASIC_PORT/evidence/gds-inspection.log)

The [ASIC report](../ASIC_PORT/STATUS.md) gives the pinned environment and replay commands. The [full Linux run archive](../ASIC_PORT/evidence/wsl-runs.tar.gz) and [SHA-256](../ASIC_PORT/evidence/wsl-runs.tar.gz.sha256) preserve the build evidence.
