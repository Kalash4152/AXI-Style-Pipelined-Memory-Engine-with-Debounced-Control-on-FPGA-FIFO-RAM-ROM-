"""Validate the delivered core views and report the physical metrics for each corner."""
import csv
import json
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent
final = root / "final"
evidence = root / "evidence"
metrics = json.loads((final / "metrics.json").read_text())
config = json.loads((evidence / "resolved.json").read_text())
corners = config["STA_CORNERS"]
assert len(set(corners)) == 9 and config["DESIGN_NAME"] == "pipeline_top"
checks = [
    "magic__drc_error__count", "klayout__drc_error__count", "design__lvs_error__count",
    "antenna__violating__nets", "antenna__violating__pins", "route__drc_errors",
    "design__xor_difference__count"
]
violations = []
for key in checks:
    value = metrics[key]
    print(key, value)
    if value != 0:
        violations.append(key)
keys = {
    "setup_ns": "timing__setup__ws", "hold_ns": "timing__hold__ws",
    "setup_tns_ns": "timing__setup__tns", "hold_tns_ns": "timing__hold__tns",
    "slew_violations": "design__max_slew_violation__count",
    "cap_violations": "design__max_cap_violation__count",
    "fanout_violations": "design__max_fanout_violation__count",
}
rows = []
for corner in corners:
    row = {field: metrics[f"{key}__corner:{corner}"] for field,key in keys.items()}
    if min(row["setup_ns"],row["hold_ns"]) < 0 or any(row[k] != 0 for k in list(keys)[2:]):
        violations.append(corner)
    rows.append({"corner":corner, **row})
with (evidence/"signoff-corners.csv").open("w",newline="") as out:
    writer = csv.DictWriter(out, fieldnames=rows[0].keys())
    writer.writeheader()
    writer.writerows(rows)
lef = (final/"lef/pipeline_top.lef").read_text()
print("LEF dimensions (um)", re.search(r"SIZE (\S+) BY (\S+) ;",lef).groups())
print("worst setup ns", min(row["setup_ns"] for row in rows))
print("worst hold ns", min(row["hold_ns"] for row in rows))
for key in ("design__die__area","design__instance__count__stdcell","design__instance__count__class:sequential_cell"):
    print(key,metrics[key])
print("violations", violations)
sys.exit(bool(violations))
