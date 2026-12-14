#!/usr/bin/env python3
"""Prepare the IG Publisher output for publishing; run before deploying.

1. Removes build outputs that repeat the terminology server's display names
   for the TW jurisdiction and the zh-TW language: qa-tx.html and the
   qa-time reports (terminology log, build diagnostics) and package-combined
   (a bundle of the dependency packages, including the FHIR core languages
   ValueSet; package.tgz is the IG's own package). They are removed from
   full-ig.zip as well.
   The jurisdiction flag image (assets/images/twn.svg) is removed too: the page
   header no longer shows a flag.
2. Converts the zh-TW label the Publisher writes on ValueSet expansion tables
   from simplified to traditional characters. It appears in the ValueSet
   pages, expansions.json/.xml and the zips that copy them.

scripts/check_jurisdiction_wording.py verifies the result. Strings are
base64-encoded for the reason given there.

Usage: clean_published_site.py <output dir>
"""
import base64
import io
import sys
import zipfile
from pathlib import Path

DROP_NAMES = {
    "qa-tx.html",
    "qa-time-report.json",
    "qa-time-report.tsv",
    "package-combined.tgz",
    "package-combined.manifest.json",
    "twn.svg",  # jurisdiction flag; no page shows it (ig/local-template)
}
TEXT_SUFFIXES = {".html", ".htm", ".json", ".xml", ".ttl", ".js", ".txt", ".csv", ".tsv", ".md"}
# (simplified, traditional)
REPLACE = [(base64.b64decode("5Y+w5rm+"), base64.b64decode("5Y+w54Gj"))]


def fix_text(data):
    for old, new in REPLACE:
        data = data.replace(old, new)
    return data


def is_text(name):
    return Path(name).suffix.lower() in TEXT_SUFFIXES


def rewrite_zip(data):
    """Return (new bytes, changed) with dropped members removed and text fixed."""
    src = zipfile.ZipFile(io.BytesIO(data))
    out = io.BytesIO()
    changed = False
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as dst:
        for info in src.infolist():
            if Path(info.filename).name in DROP_NAMES:
                changed = True
                continue
            body = src.read(info)
            if is_text(info.filename):
                fixed = fix_text(body)
            elif info.filename.lower().endswith(".zip"):
                fixed, inner = rewrite_zip(body)
                changed |= inner
            else:
                fixed = body
            changed |= fixed != body
            dst.writestr(info, fixed)
    return out.getvalue(), changed


def main():
    root = Path(sys.argv[1])
    removed = rewritten = 0
    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        if path.name in DROP_NAMES:
            path.unlink()
            removed += 1
            continue
        data = path.read_bytes()
        if is_text(path.name):
            new = fix_text(data)
            changed = new != data
        elif path.suffix.lower() == ".zip":
            new, changed = rewrite_zip(data)
        else:
            continue
        if changed:
            path.write_bytes(new)
            rewritten += 1
    print(f"Removed {removed} file(s), rewrote {rewritten} file(s) in {root}")


if __name__ == "__main__":
    main()
