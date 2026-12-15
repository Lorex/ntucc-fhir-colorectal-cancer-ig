"""Write mappings/twcr-surgery-3to2.csv from the shared CQL library.

The registry manual of ROC year 114 codes the surgical procedure of the
primary site (fields 4.1.3 and 4.1.4) with three characters. The HPA indicator
text still states its surgery conditions with the two-character codes, so a
three-character code is first mapped to its two-character code. The mapping
depends on the primary site and is maintained by the Taiwan Cancer Registry
Long Form IG as two ConceptMaps (lf-SurProcOfPriSite-3to2-conceptmap and
lf-OthSurProcOfPriSite-3to2-conceptmap) and, for offline execution, as the
generated table "Surgery Code Map" inside TWCRLFCommon.

This script copies the rows of that table for the site groups a colorectal
case can have (colon, rectosigmoid, rectum) into a CSV for the Python
reference implementation. tests/test_surgery_map.py fails when the CSV and
the vendored CQL disagree, so run this again after refreshing the vendored
copy. The mapping is the series' own reading of the two manual editions and
has not been confirmed by the authority.

usage: python3 scripts/build_surgery_map.py
"""

import csv
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "ig" / "tools" / "cql-test" / "vendor" / "twcrlf" / "TWCRLFCommon.cql"
TARGET = ROOT / "mappings" / "twcr-surgery-3to2.csv"
SITE_GROUPS = ("colon", "rectosigmoid", "rectum")
ROW = re.compile(r"Tuple \{ site: '([^']+)', code: '([^']+)', target: '([^']+)' \}")


def rows():
    found = [m.groups() for m in ROW.finditer(SOURCE.read_text(encoding="utf-8"))]
    return sorted(r for r in found if r[0] in SITE_GROUPS)


def main():
    selected = rows()
    with TARGET.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, lineterminator="\n")
        writer.writerow(["site_group", "three_character_code", "two_character_code"])
        writer.writerows(selected)
    print(f"{len(selected)} rows -> {TARGET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
