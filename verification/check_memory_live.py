"""Grade the Arty memory engine's 24-bit hardware traces."""
import csv
import sys
from pathlib import Path


def capture(path):
    with path.open(newline="", encoding="utf-8-sig") as stream:
        rows = list(csv.DictReader(stream))
    probe = "panel_trace[23:0]"
    if len(rows) != 1025 or rows[0].get(probe) != "HEX":
        raise ValueError(f"{path.name}: unexpected probe format or depth")
    samples = rows[1:]
    if [i for i, row in enumerate(samples) if row["TRIGGER"] == "1"] != [128]:
        raise ValueError(f"{path.name}: unexpected trigger position")
    return [int(row[probe], 16) for row in samples]


def check_run(folder, trial):
    reset = capture(folder / f"run{trial}_reset.csv")
    if not reset[128] & 0x10 or any(word & 0xfffff0 != 0x10 for word in reset[129:137]):
        raise ValueError(f"Run {trial}: reset did not clear output, LEDs and handshake")
    for switch in range(16):
        name = f"run{trial}_sw{switch:04b}"
        words = capture(folder / f"{name}.csv")
        starts = [i for i, word in enumerate(words) if word & 0x20]
        valid = [i for i, word in enumerate(words) if word & 0x80]
        if starts != [128] or words[128] & 0x7f != 0x60 | switch:
            raise ValueError(f"{name}: unexpected input or handshake, trace={words[128]:06X}")
        if valid != [131]:
            raise ValueError(f"{name}: expected one response three clocks after start, got {valid}")
        expected = 10 * (1 + (switch & 7))
        actual = (words[131] >> 8) & 255
        if actual != expected or any(word >> 16 != expected for word in words[132:]):
            raise ValueError(f"{name}: expected data and latched LEDs {expected}, got data {actual}")
    print(f"PASS run {trial}: reset and 16 switch inputs, handshakes, latency, data and LED bus")


if __name__ == "__main__":
    for trial in (1, 2):
        check_run(Path(sys.argv[1]), trial)
