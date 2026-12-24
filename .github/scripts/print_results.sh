#!/usr/bin/env bash
# Prints every file in DIR to the job log, gzip-compressed and base64-encoded
# between marker lines, with its SHA-256. The workflow also uploads the same
# files as an artifact; the log copy lets the results be transcribed into the
# repository from the public job log and checked against the stated hash
# (experiments/m1-device-probe/tool/extract_from_log.py).
set -euo pipefail
dir="$1"
for f in "$dir"/*; do
  [ -f "$f" ] || continue
  sum=$(shasum -a 256 "$f" | cut -d' ' -f1)
  echo "===M1-FILE-BEGIN $(basename "$f") $sum==="
  gzip -9c "$f" | base64 | tr -d '\n' | fold -w 76
  echo
  echo "===M1-FILE-END==="
done
