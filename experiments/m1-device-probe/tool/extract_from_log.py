#!/usr/bin/env python3
"""Extract result files from an M1 probes job log.

The workflow prints each result file between marker lines, gzip-compressed
and base64-encoded, with its SHA-256 (.github/scripts/print_results.sh).
This script decodes those blocks, checks each hash, and writes the files.

Usage: extract_from_log.py JOB_LOG OUT_DIR
"""

import base64
import gzip
import hashlib
import os
import re
import sys

BEGIN = re.compile(r"===M1-FILE-BEGIN (\S+) ([0-9a-f]{64})===")
END = "===M1-FILE-END==="
# GitHub prefixes every log line with an ISO timestamp and a space.
STAMP = re.compile(r"^\ufeff?\d{4}-\d{2}-\d{2}T[0-9:.]+Z ")


def main():
    log_path, out_dir = sys.argv[1], sys.argv[2]
    os.makedirs(out_dir, exist_ok=True)
    name = digest = None
    chunks = []
    written = 0
    with open(log_path, encoding="utf-8", errors="replace") as fh:
        for raw in fh:
            line = STAMP.sub("", raw.rstrip("\r\n"))
            m = BEGIN.search(line)
            if m:
                name, digest, chunks = m.group(1), m.group(2), []
                continue
            if name is None:
                continue
            if line.strip() == END:
                data = gzip.decompress(base64.b64decode("".join(chunks)))
                actual = hashlib.sha256(data).hexdigest()
                if actual != digest:
                    sys.exit(f"{name}: SHA-256 mismatch ({actual} != {digest})")
                if os.path.basename(name) != name:
                    sys.exit(f"refusing unsafe file name {name!r}")
                with open(os.path.join(out_dir, name), "wb") as out:
                    out.write(data)
                print(f"{name} {digest}")
                written += 1
                name = None
                continue
            chunks.append(line.strip())
    if written == 0:
        sys.exit("no result files found in the log")


if __name__ == "__main__":
    main()
