#!/usr/bin/env python3
"""Pick the oldest or newest installed iOS simulator runtime that Flutter
supports (iOS 15.0 or later for Flutter 3.50) and an iPhone device type for it.

Usage: pick_ios_simulator.py RUNTIMES_JSON oldest|newest
Prints shell assignments: RUNTIME_ID, RUNTIME_VERSION, DEVICE_TYPE.
"""

import json
import re
import sys

FLOOR = (15, 0)


def version_key(v):
    return tuple(int(p) for p in v.split("."))


def main():
    path, pick = sys.argv[1], sys.argv[2]
    runtimes = [
        r for r in json.load(open(path))["runtimes"]
        if r.get("platform") == "iOS" and r.get("isAvailable")
        and version_key(r["version"]) >= FLOOR
    ]
    if not runtimes:
        sys.exit("no available iOS runtime at or above the Flutter floor")
    runtimes.sort(key=lambda r: version_key(r["version"]))
    rt = runtimes[0] if pick == "oldest" else runtimes[-1]
    phones = [d for d in rt.get("supportedDeviceTypes", [])
              if d.get("productFamily") == "iPhone"]
    if not phones:
        sys.exit(f"no iPhone device type for {rt['identifier']}")
    print(f"RUNTIME_ID={rt['identifier']}")
    print(f"RUNTIME_VERSION={rt['version']}")
    # Prefer a current model: the highest-numbered plain "iPhone N" type.
    def model_number(d):
        m = re.fullmatch(r"iPhone (\d+)", d.get("name", ""))
        return int(m.group(1)) if m else -1
    phone = max(phones, key=model_number)
    print(f"DEVICE_TYPE={phone['identifier']}")
    print(f"ALL_IOS_RUNTIMES=\"{' '.join(r['version'] for r in runtimes)}\"")


if __name__ == "__main__":
    main()
