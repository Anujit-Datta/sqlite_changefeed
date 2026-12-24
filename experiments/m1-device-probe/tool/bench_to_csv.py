#!/usr/bin/env python3
"""Convert the bench suite of M1 result documents to CSV and a Markdown summary.

Usage: bench_to_csv.py OUT_CSV RESULT_JSON...

The CSV has one row per measured run: environment, operation, shape,
policy, run index, elapsed microseconds for the run, and, for single-row
transactions, the run's per-transaction p50 and p95. The Markdown summary
printed to stdout gives the median and interquartile range per cell and
the ratio of each policy's median to the baseline's.
"""

import csv
import json
import os
import sys


def main():
    out_csv, paths = sys.argv[1], sys.argv[2:]
    rows = []
    summary = []
    for path in paths:
        env = os.path.basename(path)[:-5]
        with open(path, encoding="utf-8") as fh:
            doc = json.load(fh)
        for suite in doc["results"]:
            if suite["suite"] != "bench":
                continue
            for o in suite["observations"]:
                if not o["id"].startswith("B-") or o.get("error"):
                    continue
                _, op, shape = o["id"].split("-")
                ob = o["observed"]
                base = ob["elapsed_us"]["none"]["median"]
                for policy, raw in ob["raw_elapsed_us"].items():
                    for i, us in enumerate(raw):
                        rows.append([env, op, shape, policy, i, us])
                    st = ob["elapsed_us"][policy]
                    by = ob["bytes_first_measured_run"].get(policy, {})
                    extra = ""
                    if shape == "single":
                        extra = (f"{ob['per_transaction_p50_us'][policy]['median']} / "
                                 f"{ob['per_transaction_p95_us'][policy]['median']}")
                    summary.append([env, op, shape, policy, st["median"], st["p25"], st["p75"],
                                    round(st["median"] / base, 2), ob["rows_per_run"], extra,
                                    by.get("wal_growth_bytes")])
    with open(out_csv, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["environment", "operation", "shape", "policy", "run", "elapsed_us"])
        w.writerows(rows)
    print("| Environment | Operation | Shape | Policy | Median ms | IQR ms | vs none | Median p50 / p95 per txn (µs) | WAL bytes, first measured run |")
    print("|---|---|---|---|---|---|---|---|---|")
    for env, op, shape, pol, med, p25, p75, ratio, n, extra, wal in summary:
        print(f"| {env} | {op} | {shape} | {pol} | {med/1000:.1f} | {p25/1000:.1f} to {p75/1000:.1f} | {ratio:.2f}x | {extra} | {wal} |")


if __name__ == "__main__":
    main()
