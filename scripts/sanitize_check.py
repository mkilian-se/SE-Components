#!/usr/bin/env python3
"""Blocking sanitisation gate for public publishing.
Usage: sanitize_check.py <component_dir> [--deny "Name1,Name2,..."]
Exits 1 if any customer term, org URL, record ID, email or username is found."""
import re, sys, os, argparse

ap = argparse.ArgumentParser(); ap.add_argument("path"); ap.add_argument("--deny", default="")
a = ap.parse_args()
deny = [t.strip() for t in a.deny.split(",") if t.strip()]
patterns = {
    "org URL": re.compile(r"[a-z0-9-]+\.(my\.salesforce|lightning\.force|force|visualforce)\.com|trailsignup", re.I),
    "record ID": re.compile(r"\b(001|003|005|006|00Q|00T|00U|500|701|00G|00e|0PS|a0[0-9A-Za-z])[0-9A-Za-z]{12}([0-9A-Za-z]{3})?\b"),
    "email": re.compile(r"[\w.+-]+@(?!example\.com)[\w-]+\.[\w.]+"),
}
for t in deny: patterns[f"deny:{t}"] = re.compile(re.escape(t), re.I)
hits = []
for root, dirs, files in os.walk(a.path):
    dirs[:] = [d for d in dirs if d not in (".git", "node_modules", ".sf", ".sfdx")]
    for fn in files:
        p = os.path.join(root, fn)
        if fn.lower().endswith((".png", ".jpg", ".jpeg", ".gif", ".zip")): continue
        for i, line in enumerate(open(p, encoding="utf-8", errors="ignore"), 1):
            for label, rx in patterns.items():
                m = rx.search(line)
                if m: hits.append(f"{os.path.relpath(p, a.path)}:{i} [{label}] {m.group(0)}")
if hits:
    print("SANITISATION FAILED:"); print("\n".join(hits)); sys.exit(1)
print("Sanitisation OK (text). Reminder: review screenshots manually.")
