#!/usr/bin/env python3
"""Regenerate catalog.json and the README catalog table from components/*/component.json."""
import json, glob, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REQUIRED = ["name", "label", "summary", "clouds", "targets", "objects", "lwc", "keywords", "version", "updated"]
START, END = "<!-- CATALOG:START -->", "<!-- CATALOG:END -->"

def main():
    entries, errors = [], []
    for f in sorted(glob.glob(os.path.join(ROOT, "components", "*", "component.json"))):
        folder = os.path.basename(os.path.dirname(f))
        d = json.load(open(f, encoding="utf-8"))
        missing = [k for k in REQUIRED if not d.get(k)]
        if missing: errors.append(f"{folder}: missing {missing}")
        if d.get("name") != folder: errors.append(f"{folder}: name '{d.get('name')}' must equal folder name")
        d["path"] = f"components/{folder}"
        entries.append(d)
    if errors:
        print("\n".join(errors)); sys.exit(1)
    json.dump({"components": entries}, open(os.path.join(ROOT, "catalog.json"), "w", encoding="utf-8"), indent=2, ensure_ascii=False)
    rows = ["| Component | Summary | Clouds | Placement | Version |", "|---|---|---|---|---|"]
    for e in entries:
        rows.append(f"| [{e['label']}]({e['path']}) | {e['summary']} | {', '.join(e['clouds'])} | {', '.join(e['targets'])} | {e['version']} |")
    table = "\n".join(rows) if entries else "_No components yet._"
    p = os.path.join(ROOT, "README.md"); s = open(p, encoding="utf-8").read()
    pre, rest = s.split(START, 1); _, post = rest.split(END, 1)
    open(p, "w", encoding="utf-8").write(f"{pre}{START}\n{table}\n{END}{post}")
    print(f"catalog: {len(entries)} component(s)")

if __name__ == "__main__":
    main()
