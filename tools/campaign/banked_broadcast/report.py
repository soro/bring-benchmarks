"""Generate the four-queue comparison from a completed raw archive."""

import argparse
import csv
import gzip
import hashlib
import json
import sys
from collections import defaultdict
from itertools import combinations
from pathlib import Path
from statistics import mean, median

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT))
from tools.campaign.banked_broadcast.run import CASES, schedule
from tools.campaign.useful_reader.run import ARMS, validate

BASE = "bring-spmc-4"
COARSE = "bring-banked-coarse"
PAIRS = "bring-banked-pairs"
BBQ = "pex-bbq-64"
QUEUE_NAMES = {BASE: "Two-tier", COARSE: "Banked coarse", PAIRS: "Banked pairs", BBQ: "likewise/BBQ"}
PANELS = (("mix", "Eight-word checksum and digest", "Digest rounds"),
          ("mix1-nops", "One digest round with pacing", "Reader NOPs"),
          ("minimal", "Sequence word", "Reader NOPs"),
          ("checksum", "Eight-word checksum", "Reader NOPs"))


def read_archive(raw):
    for line in (raw / "SHA256SUMS").read_text().splitlines():
        digest, filename = line.split()
        with (raw / filename).open("rb") as stream:
            if hashlib.file_digest(stream, "sha256").hexdigest() != digest:
                raise ValueError(f"Hash mismatch for {filename}")
    host = json.loads((raw / "host.json").read_text())
    if host["schedule"] != list(schedule()) or set(CASES) != set(QUEUE_NAMES):
        raise ValueError("Archive schedule or queue set differs from the collector")
    groups = defaultdict(dict)
    with gzip.open(raw / "trials.jsonl.gz", "rt") as stream:
        for job, line in zip(host["schedule"], stream, strict=True):
            row = json.loads(line)
            validate(row, job, host)
            cell = groups[row["reader_work"], row["dose"], row["case"]]
            if row["iteration"] in cell:
                raise ValueError(f"Duplicate trial {job}")
            cell[row["iteration"]] = row
    rounds = set(range(1, host["rounds"] + 1))
    if any(set(groups[work, dose, queue]) != rounds for work, dose in ARMS for queue in CASES):
        raise ValueError("Incomplete four-queue comparison")
    return groups


def mps(row):
    return row["publications_per_second"] / 1e6


def summarize(groups):
    for (work, dose, queue), by_round in sorted(groups.items()):
        rows = by_round.values()
        rates = list(map(mps, rows))
        summary = dict(work=work, dose=dose, queue=queue, rounds=len(rows), median_mps=median(rates),
                       min_mps=min(rates), max_mps=max(rates))
        summary["counter_replay_mps"] = median(r["messages"] / r["worker_probe"]["seconds"] / 1e6 for r in rows)
        for index, role in enumerate(("writer", "reader")):
            summary[f"{role}_backlog_instructions"] = median(mean(w[role] for w in r["success_windows"]) for r in rows)
            for k in ("instructions", "cycles", "retries"):
                summary[f"{role}_live_{k}"] = median(r["worker_probe"]["workers"][index][k] / r["messages"] for r in rows)
            clocks = [c["active_mhz"] for r in rows for c in r["launch"]["clocks"]["cpus"]
                      if c["cpu"] == r["cpus"][index] and c.get("active_mhz") is not None]
            summary[f"{role}_process_mhz"] = median(clocks) if clocks else ""
        yield summary


def contrast(groups, left, right, comparison):
    a, b = groups[left], groups[right]
    if a.keys() != b.keys():
        raise ValueError(f"Round mismatch in {left}, {right}")
    ratios = [mps(a[r]) / mps(b[r]) for r in a]
    return dict(comparison=comparison, work=left[0], dose=left[1], queue=left[2],
                reference_work=right[0], reference_dose=right[1], reference=right[2],
                pairs=len(ratios), wins=sum(r > 1 for r in ratios), ties=sum(r == 1 for r in ratios),
                median_paired_change_pct=100 * (median(ratios) - 1),
                queue_mps=median(map(mps, a.values())), reference_mps=median(map(mps, b.values())))


def comparisons(groups):
    for work, dose in sorted(ARMS):
        for queue, ref in combinations((PAIRS, COARSE, BASE, BBQ), 2):
            yield contrast(groups, (work, dose, queue), (work, dose, ref), "same setting")
        if dose == 0 or work == "mix":
            continue
        native_work = "minimal" if work == "minimal" else "mix"
        native_dose = int(work == "mix1-nops")
        for queue in CASES:
            for ref in CASES:
                yield contrast(groups, (work, dose, queue), (native_work, native_dose, ref), "native reference")


def write_csv(filename, rows):
    with filename.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def doses_for(work):
    return sorted({dose for arm, dose in ARMS if arm == work} | {0})


def arm(work, dose):
    # The same measured native checksum is the reference for two panels.
    if dose == 0 and work in ("checksum", "mix1-nops"):
        return "mix", int(work == "mix1-nops")
    return work, dose


def write_measurements(folder, summaries, pairs):
    by_case = {(r["work"], r["dose"], r["queue"]): r for r in summaries}
    by_pair = {(r["work"], r["dose"], r["queue"], r["reference"], r["comparison"]): r for r in pairs}
    header = "| " + " | ".join(QUEUE_NAMES[q] for q in CASES) + " |"
    lines = ["# Throughput and instruction measurements", "",
             "Each rate is the median of eight uninstrumented transfers in millions of deliveries per second. "
             "Open points show the individual runs in the figure. All four queues deliver the same "
             "64-byte record to one subscriber. [Collection protocol](protocol.md)", "",
             "![Median throughput and individual trials for four reader workloads](throughput.svg)", ""]
    for work, title, axis in PANELS:
        lines.extend([f"## {title}", "", f"| {axis} " + header, "| ---: " + "| ---: " * len(CASES) + "|"])
        for dose in doses_for(work):
            measured, level = arm(work, dose)
            values = [f"{by_case[measured, level, q]['median_mps']:.1f}" for q in CASES]
            lines.append(f"| {dose} | " + " | ".join(values) + " |")
        lines.append("")
    lines.extend(["## Banked queue comparisons", "",
                  "Each cell gives wins across eight within-round comparisons, then the median paired throughput change. "
                  "The reference always performs the same digest and checksum work. The zero-NOP reference rows isolate "
                  "how a paced banked reader compares with a peer left at its native setting.", "",
                  "| Reader workload | Reference | Banked coarse | Banked pairs |",
                  "| --- | --- | ---: | ---: |"])
    for mode, level, title, kind in (
        ("minimal", 0, "Sequence word", "same setting"),
        *(("mix", i, "Checksum" if i == 0 else f"Digest ×{i}", "same setting") for i in doses_for("mix")),
        ("mix1-nops", 12, "Digest ×1 + 12 NOPs", "same setting"),
        ("mix1-nops", 12, "Digest ×1 + 12 NOPs", "native reference"),
    ):
        for ref in (BASE, BBQ):
            label = QUEUE_NAMES[ref] + (" · zero NOPs" if kind == "native reference" else "")
            cells = []
            for q in (COARSE, PAIRS):
                r = by_pair[mode, level, q, ref, kind]
                cells.append(f"{r['wins']}/{r['pairs']} ({r['median_paired_change_pct']:+.1f}%)")
            lines.append(f"| {title} | {label} | " + " | ".join(cells) + " |")
    lines.extend(["", "## Native reader and writer costs", "",
                  "In the backlog measurements, the writer fills each burst before the reader drains it. Counters cover "
                  "successful operations and the client work over three five-lap windows per process. The concurrent "
                  "replay counts instructions, cycles and unsuccessful attempts "
                  "on the worker threads over a separate, full-length transfer. Rates in the throughput tables come from "
                  "the uninstrumented transfer. Medians below divide each counter by delivered records before combining runs.", "",
                  "| Work | Queue | Backlog instructions W / R | Live instructions W / R | Live cycles W / R | Failed writes / empty reads |",
                  "| --- | --- | ---: | ---: | ---: | ---: |"])
    for work, dose, label in (("minimal", 0, "Sequence"), ("mix", 0, "Checksum"), ("mix", 1, "Digest ×1"),
                             ("mix", 8, "Digest ×8")):
        for q in CASES:
            r = by_case[work, dose, q]
            vals = []
            for key, places in (("backlog_instructions", 2), ("live_instructions", 2),
                                ("live_cycles", 2), ("live_retries", 4)):
                vals.append(" / ".join(f"{r[f'{role}_{key}']:.{places}f}" for role in ("writer", "reader")))
            lines.append(f"| {label} | {QUEUE_NAMES[q]} | " + " | ".join(vals) + " |")
    lines.extend(["", "The complete tables include minimum and maximum throughput for each cell, counter-replay throughput, "
                  "median effective core clocks across entire worker processes, "
                  "every pair of implementations at the same padding, and every paced setting against all four unpadded "
                  "readers doing the same useful work. [Summary and counters](summary.csv) · [Paired comparisons](pairs.csv) "
                  "· [Individual trials](raw/trials.jsonl.gz)", ""])
    (folder / "measurements.md").write_text("\n".join(lines))


def plot(folder, groups):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    plt.rcParams.update({"svg.fonttype": "none", "svg.hashsalt": "banked-broadcast", "font.size": 10})
    colors = {BASE: "#34465b", COARSE: "#007a72", PAIRS: "#7653a5", BBQ: "#b95523"}
    markers = {BASE: "o", COARSE: "s", PAIRS: "D", BBQ: "^"}
    fig, axes = plt.subplots(2, 2, sharey=True, figsize=(11.2, 7.5), layout="constrained")
    for ax, (work, title, xlabel) in zip(axes.flat, PANELS):
        doses = doses_for(work)
        step = min(b - a for a, b in zip(doses, doses[1:]))
        for idx, queue in enumerate(CASES):
            x, y = [], []
            for dose in doses:
                measured, level = arm(work, dose)
                point = dose + (idx - (len(CASES) - 1) / 2) * .065 * step
                rates = list(map(mps, groups[measured, level, queue].values()))
                x.append(point)
                y.append(median(rates))
                ax.scatter([point] * len(rates), rates, marker=markers[queue], s=11, facecolors="none",
                           linewidths=.6, edgecolors=colors[queue], alpha=.42)
            ax.plot(x, y, marker=markers[queue], color=colors[queue], label=QUEUE_NAMES[queue],
                    markersize=4, linewidth=1.7)
        ax.set_title(title, loc="left", fontweight="bold")
        ax.set_xlabel(xlabel)
        ax.set_xticks(doses)
        ax.spines[["top", "right"]].set_visible(False)
        ax.grid(axis="y", alpha=.18)
    axes[0, 0].set_ylim(0, 1.05 * max(mps(r) for rows in groups.values() for r in rows.values()))
    handles, labels = axes[0, 0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="outside upper center", frameon=False, ncols=len(CASES))
    for ax in axes[:, 0]:
        ax.set_ylabel("Million deliveries per second")
    fig.savefig(folder / "throughput.svg", metadata={"Date": None})
    plt.close(fig)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    folder = parser.parse_args().folder
    groups = read_archive(folder / "raw")
    summaries = list(summarize(groups))
    pairs = list(comparisons(groups))
    write_csv(folder / "summary.csv", summaries)
    write_csv(folder / "pairs.csv", pairs)
    write_measurements(folder, summaries, pairs)
    plot(folder, groups)
