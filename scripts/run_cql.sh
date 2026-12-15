#!/usr/bin/env bash
# Translate the CQL and execute every synthetic case on cql-execution.
# Requires Java 17+ and Node 20+. Run SUSHI and scripts/build_fixtures.py first
# (the tests read tests/fixtures/cql/value-sets.json and expected.json), and
# node ig/tools/examples/build-examples.js if ig/input/examples is missing.
#
# Since 0.2.0 this is a thin wrapper around ig/tools/cql-test/run.sh, the test
# tool shared with the other cancer QI IGs. That tool resolves the TWCR_LF
# libraries from the vendored copies in ig/tools/cql-test/vendor and never
# reads or writes the FHIR package cache (~/.fhir/packages).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec "$ROOT/ig/tools/cql-test/run.sh" "$@"
