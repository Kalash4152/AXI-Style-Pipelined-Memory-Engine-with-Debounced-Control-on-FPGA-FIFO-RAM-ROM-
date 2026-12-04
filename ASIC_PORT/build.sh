set -euxo pipefail
cd "$(dirname "$0")/.."
tag=$1
e=ASIC_PORT/evidence
mkdir -p "$e"
top=$(python3 -c 'import json;print(json.load(open("ASIC_PORT/config.json"))["DESIGN_NAME"])')
sim() {
  name=$1; shift
  iverilog -g2012 -o "$e/$name.vvp" "$@"
  timeout 90 vvp "$e/$name.vvp" > "$e/$name.log"
}
if [[ $top == ALU ]]; then
  sim rtl-functional -s tb_alu ALU.v ALU_TB.v
  grep -E 'TOTAL=767 +PASS=767 +FAIL=0' "$e/rtl-functional.log"
  sim rtl-ordered -s tb_alu_adjacent ALU.v tb_alu_adjacent.v
  grep 'PASS 226 ordered' "$e/rtl-ordered.log"
else
  for d in 2 4 8 16; do
    sim rtl-depth-$d -s tb_pipeline -Ptb_pipeline.D=$d rtldesign.v testbench.v
    grep '512 ordered transfers' "$e/rtl-depth-$d.log"
  done
fi
librelane --version
/usr/bin/time -v -o "$e/$tag-resources.log" librelane --run-tag "$tag" ASIC_PORT/config.json > "$e/$tag-flow.log" 2>&1
