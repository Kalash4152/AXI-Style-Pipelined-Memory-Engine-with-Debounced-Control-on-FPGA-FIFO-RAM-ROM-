from pathlib import Path
import hashlib, struct, sys
# Verify the stream itself, including complete records and structure references.
path = Path(sys.argv[1])
data = path.read_bytes()
offset = 0
defined, referenced = set(), set()
last = None
while offset < len(data):
    size, kind, dtype = struct.unpack_from(">HBB", data, offset)
    if size < 4 or size % 2 or offset + size > len(data):
        raise ValueError(f"invalid record at byte {offset}")
    if kind in (6, 18):
        name = data[offset + 4:offset + size].rstrip(b"\x00").decode("ascii")
        (defined if kind == 6 else referenced).add(name)
    last = kind
    offset += size
assert last == 4, "missing ENDLIB"
assert not referenced - defined, "unresolved GDS structure reference"
assert defined - referenced == {"pipeline_top"}, defined - referenced
print("GDSII top=pipeline_top; structures=",len(defined),"; unresolved references=0; bytes=",len(data))
print("SHA256", hashlib.sha256(data).hexdigest())
