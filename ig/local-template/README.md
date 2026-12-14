# Local template

Inherits `fhir2.base.template#0.1.0` (the only published version) and overrides
these files:

- `layouts/layout-profile-history.html` — upstream line 14 repeats the page
  heading as an unclosed `<h2 id="root">`. That produced one QA error per
  profile ("more than one top level heading") plus malformed-HTML and
  duplicate-id warnings. The override deletes that line; nothing else differs.
- `includes/fragment-pagebegin.html` and `includes/fragment-resourceTable.html`
  — upstream shows the jurisdiction as a flag image labelled with the ISO 3166
  display name for the code. This IG shows no jurisdiction flag: the header
  override drops the jurisdiction loop, and the resource-table override never
  lists a resource jurisdiction. Every other line is upstream's.
  `sushi-config.yaml` keeps `jurisdiction: urn:iso:std:iso:3166#TW` with no
  display, so the resources themselves carry only the code.

Keep the two include overrides when moving to a newer template version: the
display name comes from the ISO 3166 code system, not from the template, so an
upstream fix to the profile-history layout does not remove the need for them.
For the layout override: remove it and set
`template = fhir2.base.template#<version>` in `ig.ini` once the upstream
template is fixed, but keep this folder for the includes.

The header is not the only generated place with such names: the terminology
log (`qa-tx.html`), `package-combined.tgz` (dependency bundle, including the
FHIR core languages ValueSet) and the zh-TW label on ValueSet expansion tables
(simplified characters) carry them too. Before deploying,
`.github/workflows/pages.yml` runs `scripts/clean_published_site.py` (drops
those files and the flag image, converts the label to traditional characters) and
`scripts/check_jurisdiction_wording.py`, which fails the deploy if any
disallowed wording is left in a published file, including files inside
archives.
