set -euxo pipefail
cd "$(dirname "$0")/.."
e=ASIC_PORT/evidence
tag=$1
run=ASIC_PORT/runs/$tag
top=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["DESIGN_NAME"])' "$run/resolved.json")
models=~/.ciel/ciel/sky130/versions/8afc8346a57fe1ab7934ba5a6056ea8b43078e71/sky130A/libs.ref/sky130_fd_sc_hd/verilog
sim() {
 name=$1
 shift
 iverilog -g2012 -DFUNCTIONAL -DUNIT_DELAY= -s "$name" -o "$e/$tag-$name.vvp" "$models/primitives.v" "$models/sky130_fd_sc_hd.v" "$run/final/nl/$top.nl.v" "$@"
 timeout 120 vvp "$e/$tag-$name.vvp" > "$e/$tag-$name.log"
}
if [[ $top == ALU ]]; then
 sim tb_alu ALU_TB.v
 grep -E 'TOTAL=767 +PASS=767 +FAIL=0' "$e/$tag-tb_alu.log"
 sim tb_alu_adjacent tb_alu_adjacent.v
 grep 'PASS 226 ordered' "$e/$tag-tb_alu_adjacent.log"
else
 sed 's/pipeline_top #(.DATA_WIDTH(W), .DEPTH(D)) dut/pipeline_top dut/' testbench.v > "$e/tb_pipeline_fixed_depth.v"
 sim tb_pipeline "$e/tb_pipeline_fixed_depth.v"
 grep '512 ordered transfers' "$e/$tag-tb_pipeline.log"
fi
