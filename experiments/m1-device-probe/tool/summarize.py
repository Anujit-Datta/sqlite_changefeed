#!/usr/bin/env python3
"""Print a per-platform Markdown summary of M1 result documents.

Usage: summarize.py SUITE RESULT_JSON...

For each observation of SUITE, prints one table row per result file with a
compact form of the observed value (or the error message). The tables in
docs/testing/compatibility-results.md were produced with this script and
then annotated by hand.
"""

import json
import os
import re
import sys


def compact(value, limit=110):
    text = json.dumps(value, ensure_ascii=False, separators=(",", ":"))
    return text if len(text) <= limit else text[: limit - 3] + "..."


def short_error(err):
    # Keep the SQLite message, drop wrapper noise and the SQL echo.
    m = re.search(r"(no such [a-z]+: [^ ,)(]+|near \"[^\"]+\": syntax error|"
                  r"database is locked|JSON cannot hold BLOB values|"
                  r"IntentionalRollback|[A-Za-z ]+ \(code \d+[^)]*\))", err)
    return "error: " + (m.group(1) if m else err[:80])


def main():
    suite, paths = sys.argv[1], sys.argv[2:]
    docs = []
    for p in paths:
        with open(p, encoding="utf-8") as fh:
            docs.append((os.path.basename(p)[:-5], json.load(fh)))
    ids = []
    for _, d in docs:
        for s in d["results"]:
            if s["suite"] == suite:
                for o in s["observations"]:
                    if o["id"] not in ids:
                        ids.append(o["id"])
    for oid in ids:
        question = None
        rows = []
        for name, d in docs:
            for s in d["results"]:
                if s["suite"] != suite:
                    continue
                for o in s["observations"]:
                    if o["id"] != oid:
                        continue
                    question = o["question"]
                    cell = short_error(o["error"]) if o.get("error") else compact(o["observed"])
                    rows.append((name, d["environment"]["sqlite_version"], cell))
        print(f"\n#### {oid}: {question}\n")
        print("| Environment | SQLite | Observed |")
        print("|---|---|---|")
        for name, ver, cell in rows:
            print(f"| {name} | {ver} | `{cell.replace('|', '¦')}` |")


if __name__ == "__main__":
    main()
