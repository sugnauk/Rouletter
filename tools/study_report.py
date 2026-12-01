#!/usr/bin/env python3
"""Merge study dumps from `tools/sim.gd -- study ...` and report death risk and pacing.

    python3 tools/study_report.py out.md dump1.json [dump2.json ...]

Writes a Markdown report: per wheel and bot, the death rate at every table (with run counts),
survival after each night, spins used to clear vs balls available, how hard tables were cleared,
how close deaths came, cash at each Cage and the build's growth night by night. Also writes
<out>.json with the same numbers for charts.
"""
import json
import statistics as st
import sys
from collections import defaultdict

TABLES = ["Floor", "High Roller", "Enforcer"]


def med(xs):
    return st.median(xs) if xs else None


def pct(xs, q):
    if not xs:
        return None
    s = sorted(xs)
    return s[min(len(s) - 1, int(q * len(s)))]


def fmt(x, nd=1):
    return "–" if x is None else f"{x:.{nd}f}"


def analyse(runs):
    """Numbers for one group of runs (one wheel and bot)."""
    reached = defaultdict(int)
    died = defaultdict(int)
    used = defaultdict(list)       # spins used on clears
    avail = defaultdict(list)
    spare = defaultdict(list)
    margin = defaultdict(list)     # Take / payment on clears
    close = defaultdict(list)      # Take / payment on deaths
    swing = defaultdict(list)      # best spin's share of the table's Take (clears)
    cash_in = defaultdict(list)    # by night
    spent = defaultdict(list)
    growth = defaultdict(lambda: defaultdict(list))
    for r in runs:
        for t in r["tables"]:
            i = t["idx"]
            reached[i] += 1
            if t["cleared"]:
                used[i].append(t["used"])
                avail[i].append(t["avail"])
                spare[i].append(t.get("spare", 0))
                if t["target"] > 0:
                    margin[i].append(t["take"] / t["target"])
                if t["take"] > 0:
                    swing[i].append(t["best"] / t["take"])
            else:
                died[i] += 1
                if t["target"] > 0:
                    close[i].append(t["take"] / t["target"])
        for c in r["cages"]:
            cash_in[c["night"]].append(c["cash_in"])
            spent[c["night"]].append(c["spent"])
        for n in r["nights_at"]:
            for k in ("chips", "levels", "rules", "rule_levels", "upgrades", "cash", "stack"):
                growth[n["night"]][k].append(n[k])
    nights = max([i // 3 for i in reached] + [0]) + 1
    rows = []
    alive = 1.0
    for night in range(nights):
        row = {"night": night + 1, "tables": []}
        for t in range(3):
            i = night * 3 + t
            if reached[i] == 0:
                row["tables"].append(None)
                continue
            d = died[i] / reached[i]
            alive *= 1 - d
            row["tables"].append({
                "reached": reached[i], "died": died[i], "death": d,
                "used_mean": st.mean(used[i]) if used[i] else None, "used_med": med(used[i]), "used_p90": pct(used[i], 0.9),
                "avail": med(avail[i]), "spare": med(spare[i]),
                "margin": med(margin[i]), "close": med(close[i]),
                "near_miss": (sum(1 for x in close[i] if x >= 0.75) / len(close[i])) if close[i] else None,
                "swing": med(swing[i]),
            })
        row["alive"] = alive
        row["cash_in"] = med(cash_in[night])
        row["spent"] = med(spent[night])
        row["growth"] = {k: med(v) for k, v in growth[night].items()}
        rows.append(row)
    wins = sum(1 for r in runs if r["won"])
    deaths_by = defaultdict(int)
    for r in runs:
        if not r["won"] and r["tables"]:
            deaths_by[r["tables"][-1]["night"] + 1] += 1
    return {"runs": len(runs), "wins": wins, "rows": rows,
            "median_night": med([r["nights"] for r in runs]),
            "spins_med": med([r["spins"] for r in runs])}


def main():
    out = sys.argv[1]
    runs = []
    for p in sys.argv[2:]:
        try:
            runs += json.load(open(p))
        except (OSError, ValueError) as e:
            print(f"skip {p}: {e}", file=sys.stderr)
    groups = defaultdict(list)
    for r in runs:
        groups[(r["wheel"], r["bot"])].append(r)
    result = {f"{w}|{b}": analyse(rs) for (w, b), rs in sorted(groups.items())}
    json.dump(result, open(out.rsplit(".", 1)[0] + ".json", "w"), indent=1)

    L = ["# Death risk and pacing study", "",
         f"{len(runs)} bot runs. Death % is the share of runs that reached a table and lost it (runs in brackets). "
         "Spins: used to clear (median, 90th percentile) of the balls available. Margin: Take ÷ payment on a clear. "
         "Close: Take ÷ payment on a loss (near misses are 75%+).", ""]
    # Summary: every wheel x bot.
    L += ["## Summary", "", "| Wheel | Bot | Runs | Won | Median nights cleared | Deadliest table | Spins/run |", "|---|---|---|---|---|---|---|"]
    for key, g in result.items():
        w, b = key.split("|")
        worst = None
        for row in g["rows"]:
            for t, cell in enumerate(row["tables"]):
                if cell and cell["reached"] >= 5 and (worst is None or cell["death"] > worst[0]):
                    worst = (cell["death"], row["night"], TABLES[t], cell["reached"])
        ws = f"N{worst[1]} {worst[2]}: {worst[0]*100:.0f}% ({worst[3]})" if worst else "–"
        L.append(f"| {w} | {b} | {g['runs']} | {100*g['wins']/max(1,g['runs']):.0f}% | {fmt(g['median_night'],0)} | {ws} | {fmt(g['spins_med'],0)} |")
    L.append("")
    for key, g in result.items():
        w, b = key.split("|")
        L += [f"## {w}, {b} bot ({g['runs']} runs, {100*g['wins']/max(1,g['runs']):.0f}% won)", "",
              "| Night | Floor death | High Roller death | Enforcer death | Alive after | Spins to clear (F / HR / E) | Margin (F / HR / E) | Cash at Cage | Chips / levels / rules |",
              "|---|---|---|---|---|---|---|---|---|"]
        for row in g["rows"]:
            cells, spins, marg = [], [], []
            for cell in row["tables"]:
                if cell is None:
                    cells.append("–"); spins.append("–"); marg.append("–")
                    continue
                cells.append(f"{cell['death']*100:.0f}% ({cell['reached']})")
                spins.append(f"{fmt(cell['used_med'],0)}/{fmt(cell['avail'],0)}" + (f" p90 {cell['used_p90']}" if cell['used_p90'] is not None else ""))
                marg.append(fmt(cell["margin"], 2))
            gr = row["growth"]
            L.append(f"| {row['night']} | {cells[0]} | {cells[1]} | {cells[2]} | {row['alive']*100:.0f}% | {' / '.join(spins)} | {' / '.join(marg)} | "
                     f"${fmt(row['cash_in'],0)} | {fmt(gr.get('chips'),0)} / {fmt(gr.get('levels'),0)} / {fmt(gr.get('rules'),0)} |")
        L.append("")
    open(out, "w").write("\n".join(L))
    print(f"wrote {out} ({len(runs)} runs, {len(result)} groups)")


if __name__ == "__main__":
    main()
