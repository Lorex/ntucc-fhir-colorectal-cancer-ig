"""Make the canonical URL of every resource defined by this IG open its page.

A canonical URL such as <canonical>/CodeSystem/crc-outside-data is an
identifier, but people and tools also follow it as a link. The IG Publisher
only writes the page <canonical>/CodeSystem-crc-outside-data.html, so on a
static host the canonical URL itself answers 404.

This script adds one small redirect page per resource to the built site:
<output>/<ResourceType>/<id>/index.html, which sends the browser to
../../<ResourceType>-<id>.html (the home page for the ImplementationGuide
resource). A static host (GitHub Pages included) serves
that page for both <canonical>/<ResourceType>/<id> and the same URL with a
trailing slash, so no server configuration is needed.

The list of resources is read from the built site itself: every
<ResourceType>-<id>.json in the output folder whose "url" is
<canonical>/<ResourceType>/<id>. Resources that only travel with this IG but
belong to another canonical (the ICD-O-3 code list copy) are skipped.

usage: python3 scripts/add_canonical_redirects.py ig/output
"""

import html
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

PAGE = """<!DOCTYPE html>
<html lang="zh-TW">
<head>
<meta charset="utf-8"/>
<title>{title}</title>
<link rel="canonical" href="{target}"/>
<meta http-equiv="refresh" content="0; url={target}"/>
<script>window.location.replace("{target}" + window.location.hash);</script>
</head>
<body>
<p>這個網址是 {title} 的識別網址，說明頁在 <a href="{target}">{target}</a>。</p>
</body>
</html>
"""


def canonical_base():
    config = (ROOT / "ig" / "sushi-config.yaml").read_text(encoding="utf-8")
    return re.search(r"^canonical:\s*(\S+)", config, flags=re.M).group(1).rstrip("/")


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    output = Path(sys.argv[1])
    base = canonical_base()
    written = 0
    for path in sorted(output.glob("*-*.json")):
        try:
            resource = json.loads(path.read_text(encoding="utf-8"))
        except (ValueError, UnicodeDecodeError):
            continue
        if not isinstance(resource, dict):
            continue
        kind, rid = resource.get("resourceType"), resource.get("id")
        if not kind or not rid or resource.get("url") != f"{base}/{kind}/{rid}":
            continue
        if path.name != f"{kind}-{rid}.json":
            continue
        page = f"{kind}-{rid}.html"
        if kind == "ImplementationGuide":
            # The IG resource has no page of its own. Its page is the home page.
            page = "index.html"
        if not (output / page).exists():
            continue
        folder = output / kind / rid
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "index.html").write_text(
            PAGE.format(title=html.escape(f"{kind}/{rid}"), target=f"../../{page}"), encoding="utf-8")
        written += 1
    print(f"Wrote {written} canonical redirect page(s) under {output}")
    return 0 if written else 1


if __name__ == "__main__":
    sys.exit(main())
