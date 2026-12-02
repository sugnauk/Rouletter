#!/usr/bin/env python3
"""Even out the wheels: scale each wheel's payment multiplier ("target" in core/wheels.gd) so
every wheel is about as survivable as the European one, by simulation.

    python3 tools/tune_wheels.py --godot PATH [--runs 40] [--iters 2] [--apply]

The measure is a run's nights cleared (smart bot), compared with the European wheel's on the same
seeds; a wheel whose runs last less gets its payments eased, one that lasts longer gets them
raised (a damped step on the ratio). The European wheel stays at its own multiplier.
"""
import argparse
import json
import math
import os
import re
import statistics as st
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tune import simulate  # noqa: E402

WHEELS_GD = os.path.join(os.path.dirname(__file__), "..", "core", "wheels.gd")
ORDER = ["french", "european", "american", "mini", "twin", "crooked", "carousel", "no_zero"]


def read_mults():
    src = open(WHEELS_GD).read()
    out = {}
    for w in ORDER:
        i = src.index(f'\t"{w}": {{')
        j = src.index("\n\t}", i)
        m = re.search(r'"target": ([0-9.]+)', src[i:j])
        out[w] = float(m.group(1)) if m else 1.0
    return out


def write_mult(w, v):
    src = open(WHEELS_GD).read()
    i = src.index(f'\t"{w}": {{')
    j = src.index("\n\t}", i)
    block = src[i:j]
    if '"target":' in block:
        block = re.sub(r'"target": [0-9.]+', f'"target": {v:.2f}', block, count=1)
    else:
        block = block.replace('"name":', f'"target": {v:.2f}, "name":', 1)
    open(WHEELS_GD, "w").write(src[:i] + block + src[j:])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--godot", required=True)
    ap.add_argument("--runs", type=int, default=40)
    ap.add_argument("--iters", type=int, default=2)
    ap.add_argument("--seed0", type=int, default=200000)
    ap.add_argument("--k", type=float, default=0.6)
    ap.add_argument("--apply", action="store_true")
    a = ap.parse_args()
    for it in range(a.iters):
        mults = read_mults()
        runs = simulate(a.godot, ORDER, a.runs // 4 if a.runs >= 4 else 1, a.seed0)
        by = {w: [r for r in runs if r["wheel"] == w] for w in ORDER}
        depth = {w: st.mean([r["nights"] + (2 if r["won"] else 0) for r in rs]) if rs else 0 for w, rs in by.items()}
        wins = {w: sum(1 for r in rs if r["won"]) / max(1, len(rs)) for w, rs in by.items()}
        ref = depth["european"]
        print(f"\n== iteration {it + 1} ({len(runs)} runs) ==")
        for w in ORDER:
            ratio = depth[w] / ref if ref > 0 else 1.0
            step = max(-0.35, min(0.35, a.k * math.log(max(0.2, ratio))))   # lasted longer -> raise payments
            new = mults[w] * math.exp(step) if w != "european" else mults[w]
            print(f"  {w:10s} runs {len(by[w]):3d}  nights {depth[w]:.2f} (eur {ref:.2f})  won {wins[w] * 100:4.1f}%  mult {mults[w]:.2f} -> {new:.2f}")
            if a.apply and w != "european":
                write_mult(w, new)


if __name__ == "__main__":
    main()
