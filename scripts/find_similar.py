#!/usr/bin/env python3
"""Reuse check: rank library components against a free-text request.
Usage: find_similar.py "stakeholder map on account with last contact" [--objects Account,Contact] [--catalog path|url] [--top 3]
Default catalog: https://raw.githubusercontent.com/mkilian-se/SE-Components/main/catalog.json
Optional GitHub code search across the owner's other repos: set GITHUB_TOKEN and pass --code-search."""
import json, re, sys, argparse, urllib.request, os

DEFAULT = "https://raw.githubusercontent.com/mkilian-se/SE-Components/main/catalog.json"
STOP = set("a an the and or with for on of to in my our is are be that this lwc component salesforce page record show".split())

def toks(s): return {w for w in re.findall(r"[a-zäöüß0-9_]+", s.lower()) if len(w) > 2 and w not in STOP}

def load(src, token=None):
    if os.path.exists(src): return json.load(open(src, encoding="utf-8"))
    req = urllib.request.Request(src, headers={"Authorization": f"Bearer {token}"} if token else {})
    return json.load(urllib.request.urlopen(req, timeout=20))

def score(req, objs, c):
    kw = toks(" ".join(c.get("keywords", [])))
    summ = toks(c.get("summary", "") + " " + c.get("label", ""))
    meta = toks(" ".join(c.get("industry", []) + c.get("clouds", []) + c.get("lwc", [])))
    s = 3 * len(req & kw) + 2 * len(req & summ) + len(req & meta)
    phrase_hits = [k for k in c.get("keywords", []) if k.lower() in " ".join(sorted(req)) or all(t in req for t in toks(k))]
    s += 3 * len(phrase_hits)
    co = {o.lower() for o in c.get("objects", [])}
    obj_hits = [o for o in objs if o.lower() in co]
    s += 2 * len(obj_hits)
    return s, sorted((req & (kw | summ | meta))), obj_hits

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("request"); ap.add_argument("--objects", default="")
    ap.add_argument("--catalog", default=DEFAULT); ap.add_argument("--top", type=int, default=3)
    ap.add_argument("--code-search", action="store_true"); ap.add_argument("--owner", default="mkilian-se")
    a = ap.parse_args(); token = os.environ.get("GITHUB_TOKEN")
    req = toks(a.request); objs = [o.strip() for o in a.objects.split(",") if o.strip()]
    cat = load(a.catalog, token)
    ranked = sorted(((score(req, objs, c), c) for c in cat.get("components", [])), key=lambda x: -x[0][0])
    out = []
    for (s, terms, oh), c in ranked[: a.top]:
        if s <= 0: continue
        fit = "strong" if s >= 12 else "partial" if s >= 5 else "weak"
        out.append({"name": c["name"], "label": c["label"], "score": s, "fit": fit, "matched_terms": terms, "matched_objects": oh,
                    "summary": c["summary"], "version": c.get("version"),
                    "url": f"https://github.com/{a.owner}/SE-Components/tree/main/{c['path']}"})
    res = {"request": a.request, "catalog_matches": out}
    if a.code_search and token:
        q = "+".join(list(req)[:4]) + f"+user:{a.owner}+extension:js-meta.xml"
        try:
            r = load(f"https://api.github.com/search/code?q={q}&per_page=10", token)
            res["code_search"] = sorted({f"{i['repository']['full_name']}/{os.path.dirname(i['path'])}" for i in r.get("items", [])})
        except Exception as e:
            res["code_search_error"] = str(e)
    print(json.dumps(res, indent=2, ensure_ascii=False))

if __name__ == "__main__":
    main()
