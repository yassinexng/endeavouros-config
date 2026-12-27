#!/usr/bin/env python3
import json, subprocess, time
import os
SER = os.environ.get("INK_PHONE_ADB", "")
def adb(*a, t=6):
    return subprocess.run(["adb", "-s", SER, *a], capture_output=True, text=True, timeout=t).stdout
try:
    t0 = time.time()
    if adb("get-state", t=3).strip() != "device":
        raise RuntimeError("offline")
    batt = adb("shell", "dumpsys", "battery")
    lvl = next((l.split(":")[1].strip() for l in batt.splitlines() if l.strip().startswith("level:")), "?")
    charging = "AC powered: true" in batt or "USB powered: true" in batt or "Wireless powered: true" in batt
    ms = int((time.time() - t0) * 1000)
    text = f"REAL · Hotspot {ms} ms · {lvl}% " + ("charging" if charging else "battery")
    print(json.dumps({"text": text, "class": "real"}))
except Exception:
    print(json.dumps({"text": "Phone · hotspot retry", "class": "offline"}))
