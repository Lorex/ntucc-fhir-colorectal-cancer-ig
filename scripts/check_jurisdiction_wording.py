#!/usr/bin/env python3
"""Fail if disallowed jurisdiction wording appears anywhere in the built IG.

Terminology servers and the FHIR core packages describe the TW jurisdiction
and the zh-TW language with names this IG must not publish, and the
Publisher's ValueSet tables use simplified characters for the zh-TW label.
The page header comes from ig/local-template; scripts/clean_published_site.py
removes or fixes the other generated places. This check covers every file,
including files nested inside zip, tgz and xlsx archives at any depth
(full-ig.zip contains other archives).

The phrases are stored base64-encoded so that the repository itself does not
contain them as text.

It also fails if an HTML page still references the jurisdiction flag image,
which the page header no longer shows.

Usage: check_jurisdiction_wording.py <output dir>
"""
import base64
import io
import sys
import tarfile
import zipfile
from pathlib import Path

# Compared against lower-cased bytes; the English entry is lower case.
_ENCODED = [
    "cHJvdmluY2Ugb2YgY2hpbmE=",
    "5Lit5Zu95Y+w5rm+",
    "5Lit5ZyL5Y+w54Gj",
    "5Lit5ZyL6Ie654Gj",
    "5Y+w5rm+55yB",
    "5Y+w54Gj55yB",
    "6Ie654Gj55yB",
    "5Y+w5rm+",
]
PHRASES = [base64.b64decode(p) for p in _ENCODED]


# The page header must not show a jurisdiction flag (ig/local-template).
FLAG_IMAGE = b"assets/images/twn.svg"


def scan(name, data, hits):
    lowered = data.lower()
    for index, phrase in enumerate(PHRASES):
        if phrase in lowered:
            hits.append((name, index))
    if name.lower().endswith((".html", ".htm")) and FLAG_IMAGE in lowered:
        hits.append((name, "flag image"))
    try:
        if zipfile.is_zipfile(io.BytesIO(data)):
            with zipfile.ZipFile(io.BytesIO(data)) as z:
                for member in z.namelist():
                    if not member.endswith("/"):
                        scan(f"{name}!{member}", z.read(member), hits)
        elif name.endswith((".tgz", ".tar.gz")):
            with tarfile.open(fileobj=io.BytesIO(data)) as t:
                for member in t.getmembers():
                    if member.isfile():
                        scan(f"{name}!{member.name}", t.extractfile(member).read(), hits)
    except (zipfile.BadZipFile, tarfile.TarError):
        pass  # not really an archive: the plain-bytes check above still ran


def main():
    root = Path(sys.argv[1])
    hits = []
    for path in sorted(root.rglob("*")):
        if path.is_file():
            scan(str(path.relative_to(root)), path.read_bytes(), hits)
    for name, index in hits:
        print(f"Disallowed jurisdiction content ({index}) found: {name}", file=sys.stderr)
    if hits:
        sys.exit(1)
    print("Jurisdiction wording check passed for", root)


if __name__ == "__main__":
    main()
