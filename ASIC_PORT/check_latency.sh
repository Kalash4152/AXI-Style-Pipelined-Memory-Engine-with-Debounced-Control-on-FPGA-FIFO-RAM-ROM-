set -euxo pipefail
cd "$(dirname "$0")/.."
e=ASIC_PORT/evidence
tb=ASIC_PORT/tb_latency.sv
models=~/.ciel/ciel/sky130/versions/8afc8346a57fe1ab7934ba5a6056ea8b43078e71/sky130A/libs.ref/sky130_fd_sc_hd/verilog
iverilog -g2012 -s tb_latency -o "$e/latency-rtl.vvp" rtldesign.v "$tb"
vvp "$e/latency-rtl.vvp" | tee "$e/latency-rtl.log"
iverilog -g2012 -DFUNCTIONAL -DUNIT_DELAY= -s tb_latency -o "$e/latency-gls.vvp" "$models/primitives.v" "$models/sky130_fd_sc_hd.v" ASIC_PORT/runs/target10/final/nl/pipeline_top.nl.v "$tb"
vvp "$e/latency-gls.vvp" | tee "$e/latency-gls.log"
