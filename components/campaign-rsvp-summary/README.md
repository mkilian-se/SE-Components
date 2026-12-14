# Campaign RSVP Summary (Salesforce LWC)

Simple RSVP counter for **event campaigns** on Salesforce core (Sales Cloud), no add-on.

![RSVP summary on an event campaign](docs/screenshot.png)

## What it does
- **Card "RSVP-Übersicht"** on the Campaign record page:
  - total invited
  - response rate ("5 von 10 haben geantwortet")
  - colour bar with the split
  - one tile per answer: *Zugesagt*, *Abgesagt*, *Keine Antwort* (+ *Geantwortet* / *Nicht versendet* only if used)
- **Tiles link to sub-campaigns:** if child campaigns end with "– Zugesagt", "– Abgesagt" or "– Keine Antwort", the tile opens them.
- **On a child campaign** the card shows the totals of the parent event.
- **Count fields on Campaign:** *Zusagen*, *Absagen*, *Keine Antwort* (`RSVP_Zusagen__c`, `RSVP_Absagen__c`, `RSVP_Offen__c`). They are kept up to date automatically by a trigger on CampaignMember (insert, update, delete, undelete). Add them to the page layout or compact layout for a plain, native display.

## Contents
| Type | Name |
|---|---|
| LWC | `campaignRsvpSummary` |
| Apex | `CampaignRsvpSummaryController`, `CampaignRsvpCounter` + tests (100 %) |
| Trigger | `CampaignMemberRsvpCount` |
| Fields | `Campaign.RSVP_Zusagen__c`, `Campaign.RSVP_Absagen__c`, `Campaign.RSVP_Offen__c` |
| Permission set | `Campaign_RSVP_Summary` |

## Installation
```bash
sf project deploy start -x manifest/package.xml -o my-org \
  --test-level RunSpecifiedTests --tests CampaignRsvpSummaryControllerTest --tests CampaignRsvpCounterTest
sf org assign permset -n Campaign_RSVP_Summary -o my-org
```
Then:
1. Open the Lightning App Builder and drag **"RSVP-Übersicht"** onto the Campaign record page.
2. Optionally add the three count fields to the compact layout / details.
3. Backfill existing campaigns once (anonymous Apex):
```apex
CampaignRsvpCounter.recalc(new Map<Id, Campaign>([SELECT Id FROM Campaign WHERE IsActive = true]).keySet().clone());
```

## Status mapping
| Campaign member status | Counted as |
|---|---|
| `Zugesagt` | Zugesagt / Zusagen |
| `Abgesagt` | Abgesagt / Absagen |
| `Eingeladen` | Keine Antwort |
| `Nicht versendet` | Nicht versendet (card only) |
| any other | Geantwortet (card only) |

Labels are German. Adjust the status names in `CampaignRsvpSummaryController` / `CampaignRsvpCounter` if your org uses other values.
