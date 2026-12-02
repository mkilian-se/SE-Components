# Contributing a component

## Structure
```
components/<kebab-case-name>/
├── component.json        # catalog metadata (required)
├── README.md             # what it does, contents, data model, install, post-install config, logic
├── docs/screenshot.png   # neutral/blurred screenshot
├── sfdx-project.json
├── manifest/package.xml
└── force-app/main/default/...
```
Folder names are generic (no customer prefix), e.g. `investor-relationship-map`, not `acme-beziehungsnetz`.

## component.json
Required: `name` (= folder), `label`, `summary`, `clouds`, `targets`, `objects`, `lwc`, `keywords`, `version` (semver), `updated` (YYYY-MM-DD).
Optional: `industry`, `apex`, `customMetadata`, `prerequisites`, `language`, `apiVersion`, `coverage`, `origin`, `derivedFrom`.

## Definition of done (before publishing)
- Deployed and visually verified in an org; Apex tests pass (>= 75 %, target 90 %+).
- All dependencies included (Apex, objects/fields, permission set, labels, static resources).
- No org-specific FlexiPages, apps or record data; page placement is documented in the README.

## Sanitisation (this repo is PUBLIC – blocking)
- No customer or prospect names, real people, user emails/usernames, org URLs, or record IDs in code, metadata, README or screenshots.
- Run: `python3 scripts/sanitize_check.py components/<name> --deny "Customer,Account names,People"` → must pass.
- Screenshots: neutral demo data or names blurred.

## Publish
```bash
python3 scripts/build_catalog.py
git add -A && git commit -m "Add <name> vX.Y.Z"
git pull --rebase && python3 scripts/build_catalog.py && (git diff --quiet || git commit -qam "Rebuild catalog") && git push
```
Updates to an existing component: bump `version`, update `updated`, commit `Update <name> vX.Y.Z`.
