# AXI-style streaming FIFO, RAM buffer and ROM lookup

RTL and testbench by me; Vivado/LibreLane automation scripted with AI assistance.

An input word transfers on `start && fifo_in_ready`. It moves through two show-ahead buffers and a registered ROM lookup. The consumer accepts the output on `out_valid && out_ready`. The implemented core has 8-bit data and depth 8. ROM address bits [2:0] select 10 × (address + 1). Active-high synchronous reset clears queued transactions. [Core RTL](rtldesign.v) · [FPGA wrapper](fpgaTOP.v)

## ASIC layout at 100 MHz

LibreLane 3.0.17 implemented `pipeline_top` in sky130A with the high-density standard-cell library. The final layout closes at 10 ns across nine extracted timing corners. [Final GDSII](ASIC_PORT/final/gds/pipeline_top.gds) · [ASIC build report](ASIC_PORT/STATUS.md)

![Final routed layout of AXI-style streaming FIFO, RAM buffer and ROM lookup](ASIC_PORT/final/render/pipeline_top.png)

| Measurement or test | Released result |
|---|---|
| Layout dimensions | 109.845 × 120.565 µm |
| ASIC area and standard cells | 13,243.5 µm² and 664 standard cells |
| ASIC worst setup / hold slack | +1.071 ns / +0.097 ns. Zero setup and hold TNS at every corner. |
| Physical signoff | Zero router, Magic and KLayout DRC violations, zero antenna violations, matching LVS and zero stream-out XOR differences |
| RTL and routed-netlist verification | 512 ordered RTL transfers at each depth 2, 4, 8 and 16. The routed depth-8 core passed 512 transfers under stalls and reset plus 32 fixed-latency checks |
| Arty A7-100T implementation | Vivado 2024.1 at 100 MHz. Worst setup / hold slack +4.603 ns / +0.017 ns. |
| USB UART board probe | 384 readbacks and six full/reset/stall signature checks passed across two sequences |
| Switch-and-button board test | Two resets and 32 transfers. Every switch value 0–15 produced the expected result three clocks after acceptance with output ready high. |

[Complete run history and reproduction commands](verification/RUNS.md) · [FPGA implementation reports](verification/implementation) · [Physical signoff](ASIC_PORT/evidence/acceptance.log) · [Timing by corner](ASIC_PORT/evidence/signoff-corners.csv)

## Use the release

- **Check the board results offline.** Run `python verification/check_memory_live.py verification/captures/20261204_173643_470` from the repository root. [Raw ILA captures and grades](verification/captures/20261204_173643_470)
- **Repeat the board test.** Program the Arty A7-100T with the matching bitstream and probes, then run `.\verification\run_memory_live.ps1` in Windows PowerShell. Follow each switch and button prompt. [Programming files](verification/programming)
- **Integrate the ASIC core.** Use the LEF, netlist, timing libraries, extracted parasitics and GDSII from the final export. The physical results cover the core. Chip-level pads, package power delivery and silicon operation remain unverified. [Integration views](ASIC_PORT/final) · [Resolved configuration](ASIC_PORT/evidence/resolved.json)
