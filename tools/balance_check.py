#!/usr/bin/env python3
"""Fail if a sim output's win rate is outside the band for its wheel.

Usage: balance_check.py SIM_OUTPUT BAND_FILE
The sim prints a line like "  european  98 ... | win 22%" per wheel.
"""
import re
import sys


def main() -> int:
    out, band_path = sys.argv[1], sys.argv[2]
    band = {}
    for line in open(band_path):
        line = line.split("#", 1)[0].split()
        if len(line) == 3:
            band[line[0]] = (int(line[1]), int(line[2]))
    bad = 0
    found = 0
    for line in open(out):
        m = re.match(r"\s*(\w+)\s.*\|\s*win\s+(\d+)%", line)
        if not m:
            continue
        found += 1
        wheel, win = m.group(1), int(m.group(2))
        lo, hi = band.get(wheel, band["default"])
        ok = lo <= win <= hi
        print(f"{wheel}: win {win}% (band {lo}-{hi}%) {'OK' if ok else 'OUT OF BAND'}")
        bad += 0 if ok else 1
    if not found:
        print("no win-rate line found in the sim output")
        return 1
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
