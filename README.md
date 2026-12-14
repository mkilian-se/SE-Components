# SE-Components

Reusable, sanitised Salesforce demo components (LWC + Apex + metadata) built by Solution Engineering.
Every component is a self-contained SFDX project that can be deployed on its own.

## Catalog

<!-- CATALOG:START -->
| Component | Summary | Clouds | Placement | Version |
|---|---|---|---|---|
| [Campaign RSVP Summary](components/campaign-rsvp-summary) | RSVP counter for event campaigns: invited, accepted, declined, no response, response rate, links to RSVP sub-campaigns; plus auto-maintained count fields on Campaign | Sales Cloud | lightning__RecordPage:Campaign | 1.0.0 |
| [Investor Relationship Map](components/investor-relationship-map) | Relationship map on Account/Contact: customer decision makers and team, advisers, introducer, last contact, activity history, owner conflict hint | Sales Cloud | lightning__RecordPage:Account, lightning__RecordPage:Contact | 1.0.0 |
<!-- CATALOG:END -->

Machine-readable index: [`catalog.json`](catalog.json). Reuse check: `python3 scripts/find_similar.py "<what you want to build>" --objects Account,Contact`. Rules for adding components: [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Install a component

```bash
cd components/<name>
sf project deploy start -x manifest/package.xml -o <org-alias> --test-level RunLocalTests
```
Then follow the component's README (permission set, post-install configuration, page placement).
