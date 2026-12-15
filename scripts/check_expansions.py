"""Check that every value set page shows a complete expansion.

Two checks, both run after the IG Publisher build:

1. For each value set defined by this IG, the number of codes in the
   expansion written by the IG Publisher (ig/output/expansions.json) equals
   the number of codes the definition enumerates. Value sets that include
   other value sets are compared against the sum of the included ones.
2. The ICD-O-3 code list copied into ig/input/resources is identical to the
   one in the Taiwan Oncology Base IG package (ignoring the narrative and the
   build date). When
   they differ the copy must be refreshed.

usage: python3 scripts/check_expansions.py [path to tw.fhir.oncology.base package dir]
The package directory defaults to ~/.fhir/packages/tw.fhir.oncology.base#current/package.
"""

import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GENERATED = ROOT / "ig" / "fsh-generated" / "resources"
OUTPUT = ROOT / "ig" / "output"
LOCAL_COPY = ROOT / "ig" / "input" / "resources" / "CodeSystem-icd-o-3.json"


def load(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def defined_count(value_set, by_url):
    total = 0
    for include in value_set["compose"]["include"]:
        if "filter" in include:
            return None
        total += len(include.get("concept", []))
        for url in include.get("valueSet", []):
            inner = by_url.get(url.split("|")[0])
            if inner is None:
                return None
            count = defined_count(inner, by_url)
            if count is None:
                return None
            total += count
        if "system" in include and "concept" not in include:
            return None
    return total


def main():
    failures = []
    value_sets = [load(p) for p in sorted(GENERATED.glob("ValueSet-*.json"))]
    by_url = {vs["url"]: vs for vs in value_sets}
    expansions_path = OUTPUT / "expansions.json"
    if not expansions_path.exists():
        print(f"FAIL {expansions_path} not found, build the IG first", file=sys.stderr)
        return 1
    expanded = {
        entry["resource"]["url"]: len(entry["resource"].get("expansion", {}).get("contains", []))
        for entry in load(expansions_path).get("entry", [])
    }
    for vs in value_sets:
        expected = defined_count(vs, by_url)
        if vs["url"] not in expanded:
            failures.append(f"{vs['id']}: no expansion in {expansions_path}")
            continue
        actual = expanded[vs["url"]]
        if expected is None:
            print(f"{vs['id']}: {actual} codes expanded (not enumerated, not compared)")
        elif actual != expected:
            failures.append(f"{vs['id']}: {actual} codes expanded, {expected} defined")
        else:
            print(f"{vs['id']}: {actual}/{expected}")

    default = Path(os.path.expanduser("~/.fhir/packages/tw.fhir.oncology.base#current/package"))
    package = Path(sys.argv[1]) if len(sys.argv) > 1 else default
    upstream_path = package / "CodeSystem-icd-o-3.json"
    if not upstream_path.exists():
        failures.append(f"{upstream_path} not found, cannot compare the ICD-O-3 copy")
    else:
        upstream, local = load(upstream_path), load(LOCAL_COPY)
        # The narrative is dropped from the copy, and the Publisher stamps a new
        # build date on every upstream build, so neither is compared.
        for key in ("text", "date"):
            upstream.pop(key, None)
            local.pop(key, None)
        if upstream != local:
            failures.append(
                "ig/input/resources/CodeSystem-icd-o-3.json differs from the Oncology Base IG "
                f"package ({upstream_path}). Copy it again without the text element.")
        else:
            print(f"ICD-O-3 copy matches {upstream_path} ({len(local['concept'])} codes)")

    for failure in failures:
        print("FAIL", failure, file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
