# Memory engine RTL-to-GDSII

The [depth-8 core layout](final/gds/pipeline_top.gds) closes at 100 MHz with 1.070676 ns setup slack and 0.097041 ns hold slack in the worst extracted corners. [Nine-corner table](evidence/signoff-corners.csv)

| Build check | Evidence |
|---|---|
| Source | Revision c8fce48876909c1eb21f620201d9b55d4ed643cf, sole synthesis file rtldesign.v. Default parameters give width 8, depth 8, address width 3. |
| Functional | The supplied RTL bench passed 512 transfers each at depths 2, 4, 8 and 16. The [functional gate simulation](evidence/target10-tb_pipeline.log) passed 512 transfers with stalls and reset on the depth-8 routed netlist. Only the DUT parameter override was removed from the gate bench because synthesis fixes the parameters. |
| Layout | 109.845 by 120.565 micrometres. Standard cells implement storage with combinational reads. [Physical checks](evidence/acceptance.log) and [GDS structure and digest](evidence/gds-inspection.log). |
| Timing | LibreLane 3.0.17 Classic, sky130A HD, 10 ns rise-to-rise, 2 ns external input/output delays. All nine RC/PVT combinations have zero setup/hold TNS and zero slew, capacitance and fanout violations. [Resolved settings](evidence/resolved.json) |
| Physical verification | Router, Magic and KLayout DRC, LVS errors, antenna violations and stream-out XOR differences all zero. |
| Warnings | The [three RTL lint warnings](evidence/verilator-lint.log) concern ROM expression width, address narrowing and unused high bits. ROM entries 10 through 80 all fit. Five unused top input bits are expected because only in_data[2:0] selects the ROM entry. The antenna-property report also lists out_data[0] and out_data[7]. Each is driven by its own constant-low cell in the routed netlist, as required by the ROM contents. [Pin report](evidence/antenna-port-properties.yaml) |
| Resources | The physical flow took 2m31s, with peak process RSS of 555,920 KiB. [Resource log](evidence/target10-resources.log) |

For reproduction, copy the pinned source, testbench and ASIC_PORT build inputs to a Linux filesystem. Inside the pinned LibreLane Nix shell, run `taskset -c 0,1 bash ASIC_PORT/build.sh replay` followed by `bash ASIC_PORT/check_netlist.sh replay`. The final core views are under ASIC_PORT/runs/replay/final. The delivered final/ directory includes the same view types. Functional gate simulation uses zero-delay library models. Extracted STA supplies the timing evidence. Package-level power delivery and silicon operation are unverified.

The dedicated [latency test](tb_latency.sv) also passed for both RTL and the routed netlist. All 32 transfers retired exactly three rising edges after acceptance with out_ready held high. [Routed timing-in-cycles log](evidence/latency-gls.log)
