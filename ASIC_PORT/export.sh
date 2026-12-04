set -eu
cd ~/asic/github_axi/ASIC_PORT
tag=$1
dst=/mnt/c/vivado_verilog_proj/github_axi/ASIC_PORT
run=runs/$tag
mkdir -p "$dst/final" "$dst/evidence/signoff"
rsync -a "$run/final/" "$dst/final/"
rsync -a "$run/resolved.json" "$run/warning.log" "$run/error.log" "$dst/evidence/"
rsync -a --exclude='*.vvp' evidence/ "$dst/evidence/"
for step in "$run"/*-openroad-stapostpnr "$run"/*-netgen-lvs "$run"/*-misc-reportmanufacturability; do
    name=$(basename "$step")
    mkdir -p "$dst/evidence/signoff/$name"
    rsync -a --include="*/" --include='*.rpt' --include='*.log' --include='*.json' --exclude='*' "$step/" "$dst/evidence/signoff/$name/"
done