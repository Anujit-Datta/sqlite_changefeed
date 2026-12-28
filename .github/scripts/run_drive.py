#!/usr/bin/env python3
"""Run flutter drive for the M1 probes and make sure the result file exists.

The normal path is unchanged: the driver (test_driver/integration_test.dart)
receives the result document through integration_test's reportData and
writes it to --out. On some Android API 34 emulator runs the test passed but
the driver never received the data, and flutter drive waited until the job
timed out. The device also prints the document to its console
(integration_test/m1_test.dart), and flutter drive echoes that console, so
this wrapper:

1. streams flutter drive's output to the job log and watches it;
2. decodes the device's copy when its end marker arrives;
3. if flutter drive has not exited GRACE seconds after the tests passed,
   stops it and writes the device's copy to --out (compact JSON, as the
   device produced it), with a sidecar note saying where it came from;
4. if flutter drive prints nothing for IDLE seconds before the tests pass
   (an iOS simulator install or launch that never returned), or fails before
   the tests pass (an emulator going offline, a dependency download refused
   with HTTP 429), stops it and runs it again, up to RETRIES more times;
5. exits 0 only when the tests reported success and --out exists.

Usage: run_drive.py --out PATH [--grace S] [--idle S] [--retries N]
                    [--pause S] [--timeout S] -- CMD...
"""

import argparse
import base64
import gzip
import os
import queue
import re
import signal
import subprocess
import sys
import threading
import time

BEGIN = "===M1-DEVICE-BEGIN==="
END = re.compile(r"===M1-DEVICE-END (\d+)===")
CHUNK = re.compile(r"M1D:([A-Za-z0-9+/=]+)\s*$")
PASSED = "All tests passed!"


def reader(stream, lines):
    for raw in iter(stream.readline, b""):
        lines.put(raw.decode("utf-8", errors="replace"))
    lines.put(None)


def stop(proc):
    """Interrupt flutter drive, then kill its process group if it lingers."""
    for sig, wait in ((signal.SIGINT, 20), (signal.SIGKILL, 10)):
        try:
            os.killpg(proc.pid, sig)
        except ProcessLookupError:
            return
        try:
            proc.wait(timeout=wait)
            return
        except subprocess.TimeoutExpired:
            continue


def run_once(cmd, grace, idle, deadline):
    """Run CMD once. Returns (exit code, stop reason, passed, device copy)."""
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            start_new_session=True)
    lines = queue.Queue()
    threading.Thread(target=reader, args=(proc.stdout, lines), daemon=True).start()

    last_output = time.monotonic()
    collecting, chunks = False, []
    device_copy = None
    passed_at = None
    stopped_by = None
    eof = False

    while True:
        now = time.monotonic()
        if passed_at is not None and device_copy is not None and now - passed_at > grace:
            stopped_by = "grace"
        elif passed_at is None and now - last_output > idle:
            stopped_by = "idle"
        elif now > deadline:
            stopped_by = "timeout"
        if stopped_by:
            print(f"::warning::flutter drive still running ({stopped_by}); stopping it", flush=True)
            stop(proc)
            break
        try:
            line = lines.get(timeout=1)
        except queue.Empty:
            if eof and proc.poll() is not None:
                break
            continue
        if line is None:
            eof = True
            if proc.poll() is None:
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    pass
            if proc.poll() is not None:
                break
            continue
        last_output = time.monotonic()
        sys.stdout.write(line)
        sys.stdout.flush()
        if PASSED in line and passed_at is None:
            passed_at = last_output
        if BEGIN in line:
            collecting, chunks = True, []
            continue
        if collecting:
            m = END.search(line)
            if m:
                collecting = False
                b64 = "".join(chunks)
                if len(b64) != int(m.group(1)):
                    print(f"::warning::device copy incomplete ({len(b64)} of {m.group(1)} characters)", flush=True)
                    continue
                try:
                    device_copy = gzip.decompress(base64.b64decode(b64))
                except (ValueError, OSError) as e:
                    print(f"::warning::device copy unreadable: {e}", flush=True)
                continue
            m = CHUNK.search(line)
            if m:
                chunks.append(m.group(1))

    rc = proc.wait()
    print(f"flutter drive exit code: {rc}", flush=True)
    return rc, stopped_by, passed_at is not None, device_copy


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--grace", type=int, default=120)
    ap.add_argument("--idle", type=int, default=600)
    ap.add_argument("--retries", type=int, default=1)
    ap.add_argument("--pause", type=int, default=60)
    ap.add_argument("--timeout", type=int, default=3600)
    ap.add_argument("cmd", nargs=argparse.REMAINDER)
    args = ap.parse_args()
    cmd = args.cmd[1:] if args.cmd[:1] == ["--"] else args.cmd
    if not cmd:
        sys.exit("no command given")

    deadline = time.monotonic() + args.timeout
    rc = 1
    for attempt in range(1, args.retries + 2):
        if attempt > 1:
            print(f"::warning::retrying flutter drive (attempt {attempt}) in {args.pause} s", flush=True)
            time.sleep(args.pause)
        rc, stopped_by, passed, device_copy = run_once(cmd, args.grace, args.idle, deadline)
        if os.path.exists(args.out):
            # The driver wrote the file. Keep its exit code unless we
            # stopped it after the tests had passed.
            return 0 if stopped_by == "grace" else rc
        if passed and device_copy is not None:
            os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
            with open(args.out, "wb") as fh:
                fh.write(device_copy)
            with open(args.out + ".recovered.txt", "w", encoding="utf-8") as fh:
                fh.write("The driver did not deliver reportData. This file is the copy the\n"
                         "device printed to its console, decoded by .github/scripts/run_drive.py.\n"
                         f"Attempt {attempt}; flutter drive was stopped: {stopped_by or 'no, it exited without writing'}.\n")
            print(f"::warning::wrote {args.out} from the device console copy", flush=True)
            return 0
        if passed:
            # The tests ran and passed but no copy arrived; a retry would
            # only repeat a passing run, so report it as it is.
            break
        if stopped_by == "timeout":
            break
    print("::error::no result file: the tests did not pass or the device copy was not received", flush=True)
    return rc or 1


if __name__ == "__main__":
    sys.exit(main())
