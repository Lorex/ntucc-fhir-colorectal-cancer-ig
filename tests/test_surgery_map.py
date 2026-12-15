"""The surgery code table used by the Python reference implementation must be
the same as the one the CQL uses (the generated table in the vendored
TWCRLFCommon), restricted to the colorectal site groups."""

import csv
import importlib.util
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def _generator():
    spec = importlib.util.spec_from_file_location("build_surgery_map", ROOT / "scripts" / "build_surgery_map.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def test_csv_matches_the_vendored_cql_table():
    generator = _generator()
    with (ROOT / "mappings" / "twcr-surgery-3to2.csv").open(encoding="utf-8", newline="") as handle:
        rows = [tuple(r) for r in csv.reader(handle)][1:]
    assert rows == generator.rows()
    assert {r[0] for r in rows} == {"colon", "rectosigmoid", "rectum"}


def test_reference_surgery_two_character_code():
    from reference.crc_indicators import surgery_between, surgery_two_character_code

    # Two characters are returned as they are, mapped or not.
    assert surgery_two_character_code("30", "C187") == "30"
    assert surgery_two_character_code("2E", "C187") == "2E"
    assert surgery_two_character_code("30", None) == "30"
    # Three characters depend on the site group. Not every mapping is "drop the last digit".
    assert surgery_two_character_code("401", "C187") == "40"
    assert surgery_two_character_code("330", "C187") == "30"
    assert surgery_two_character_code("291", "C187") == "20"
    assert surgery_two_character_code("300", "C209") == "30"
    # No site, a site outside the colorectal groups, or a code the group does not have.
    assert surgery_two_character_code("300", None) is None
    assert surgery_two_character_code("300", "C504") is None
    assert surgery_two_character_code("310", "C187") is None
    assert surgery_two_character_code("0300", "C187") is None
    assert surgery_two_character_code("3", "C187") is None

    assert surgery_between("300", "C187", 30, 90) is True
    assert surgery_between("270", "C187", 30, 90) is False
    assert surgery_between("2E0", "C187", 30, 90) is False
    assert surgery_between("990", "C187", 30, 90) is False
    assert surgery_between(None, "C187", 30, 90) is False
