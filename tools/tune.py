#!/usr/bin/env python3
"""Tune each night's payment (Content.NIGHT_TARGETS) towards a survival curve, by simulation.

    python3 tools/tune.py --godot PATH [--wheels european] [--runs 40] [--iters 3] [--apply]

Each iteration runs the smart bot in 4 parallel batches (tools/sim.gd study mode, the same seeds
every iteration so changes compare like for like), measures how many runs survive each night,
and scales that night's first payment up where too many survive, down where too few do (a damped
log-odds step). With --apply the new curve is written into core/content.gd after each iteration.

Target curve (Balatro-like): night 1 is gentle, every later night bites a little:
    night 1: 92% of runs survive it; nights 2+: 84% each  ->  about 27% reach the 1M goal.
"""
import argparse
import json
import math
import os
import re
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(__file__))
from study_report import analyse  # noqa: E402

CONTENT = os.path.join(os.path.dirname(__file__), "..", "core", "content.gd")
SURVIVE = [0.92] + [0.84] * 9


def read_targets():
    src = open(CONTENT).read()
    m = re.search(r"const NIGHT_TARGETS := \[([^\]]*)\]", src)
    return [float(x) for x in m.group(1).split(",")]


def write_targets(ts):
    src = open(CONTENT).read()
    body = ", ".join(f"{t:.1f}" for t in ts)
    src = re.sub(r"const NIGHT_TARGETS := \[[^\]]*\]", f"const NIGHT_TARGETS := [{body}]", src, count=1)
    open(CONTENT, "w").write(src)


def simulate(godot, wheels, runs, seed0, bot="smart", procs=4):
    tmp = tempfile.mkdtemp(prefix="tune_")
    jobs = []
    for i in range(procs):
        dump = os.path.join(tmp, f"d{i}.json")
        cmd = [godot, "--headless", "--path", os.path.join(os.path.dirname(__file__), ".."), "-s", "tools/sim.gd", "--",
               "study", f"runs={runs}", f"bots={bot}", f"wheels={','.join(wheels)}", f"seed0={seed0 + i * 1000}", f"dump={dump}"]
        jobs.append((subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), dump))
    out = []
    for p, dump in jobs:
        p.wait()
        try:
            out += json.load(open(dump))
        except (OSError, ValueError):
            pass
    return out


def survival_by_night(g):
    """Share of runs entering each night that get through it."""
    prev = 1.0
    out = []
    for row in g["rows"]:
        if prev <= 0:
            break
        entered = row["tables"][0]["reached"] if row["tables"][0] else 0
        out.append((row["alive"] / prev if prev > 0 else 0.0, entered))
        prev = row["alive"]
    return out


def logit(p):
    p = min(max(p, 0.02), 0.995)
    return math.log(p / (1 - p))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--godot", required=True)
    ap.add_argument("--wheels", default="european")
    ap.add_argument("--runs", type=int, default=40)
    ap.add_argument("--iters", type=int, default=3)
    ap.add_argument("--seed0", type=int, default=100000)
    ap.add_argument("--k", type=float, default=0.35)
    ap.add_argument("--apply", action="store_true")
    a = ap.parse_args()
    wheels = a.wheels.split(",")
    for it in range(a.iters):
        ts = read_targets()
        runs = simulate(a.godot, wheels, a.runs, a.seed0)
        g = analyse(runs)
        surv = survival_by_night(g)
        won = g["wins"] / max(1, g["runs"])
        print(f"\n== iteration {it + 1}: {g['runs']} runs, won {won * 100:.0f}% ==")
        new = list(ts)
        for n, (s, entered) in enumerate(surv):
            if n >= len(ts) or entered < 8:
                continue
            want = SURVIVE[n]
            step = a.k * (logit(s) - logit(want))   # survived too often -> raise the payment
            step = max(-0.5, min(0.5, step))
            new[n] = ts[n] * math.exp(step)
            print(f"  night {n + 1}: entered {entered:4d}, survived {s * 100:5.1f}% (want {want * 100:.0f}%)  payment {ts[n]:.0f} -> {new[n]:.0f}")
        # Payments must still climb night on night.
        for n in range(1, len(new)):
            new[n] = max(new[n], new[n - 1] * 1.5)
        if a.apply:
            write_targets(new)
            print("  written:", ", ".join(f"{t:.0f}" for t in new))


if __name__ == "__main__":
    main()
