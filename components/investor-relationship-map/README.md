# Investor Relationship Map (Salesforce LWC)

A lightweight relationship map for **investor relations / private markets** on Salesforce core (Sales Cloud). It needs no add-on and no Financial Services Cloud licence.

![Investor Relationship Map on an investor account](docs/screenshot.png)

*Example: a family office account with decision makers, team, advisers and introducer. Hovering over the last contact shows the latest activities with that person. Colleague names are blurred.*

## What it does

**On the Account (investor / customer)**
- Three columns:
  - **Customer:** decision makers and team.
  - **Customer's advisers:** law firm, investment consultant.
  - **Introducer:** who brought the relationship in.
- Status badge: *Existing investor · Fund II, Fund III* or *Prospect*.
- Per person: roles, ★ decision maker, last contact (real activity date and colleague), ⚠ after more than 90 days without contact.
- Hover over the last contact to see the latest 3 activities with that person. Click it for the full history in a modal (type, date, colleague, notes).
- Hover over "2 more customers" to see the other investors an adviser or contact is linked to, with links.
- Action menu per person:
  - send email (opens the Salesforce email composer)
  - schedule a meeting
  - follow-up task
  - mark as decision maker
  - open contact

**On the Contact**
- Linked investors, the relationship owner, invested funds and the open deal.
- A notice such as "*Colleague X owns this relationship – last contact on …*", so two people don't approach the same contact.

The UI labels are German (e.g. *Kunde*, *Berater des Kunden*, *Vermittler*, *Entscheider*). Adjust them in `investorRelationshipMap.js` / `.html` if needed.

## Contents

| Type | Name |
|---|---|
| LWC | `investorRelationshipMap`, `investorActivityModal` |
| Apex | `InvestorRelationshipController` + test class (100 % coverage) |
| Custom object | `Fund__c` + lookup `Opportunity.Fund__c` |
| Fields | `Contact.Contact_Category__c`, `Contact.Events_Only__c` |
| Permission set | `Investor_Relationship_Map` |

Data model: standard `AccountContactRelation` (Contacts to Multiple Accounts), `Contact`, `Task`, `Event`, `Opportunity`.

## Installation

Prerequisites: Salesforce CLI, and **Contacts to Multiple Accounts** enabled in the target org (Setup → Account Settings).

```bash
# deploy (authenticated org alias: my-org)
sf project deploy start -x manifest/package.xml -o my-org \
  --test-level RunSpecifiedTests --tests InvestorRelationshipControllerTest

# grant access
sf org assign permset -n Investor_Relationship_Map -o my-org
```

Then open the Lightning App Builder and drag **"Investor Relationship Map"** onto the Account and Contact record pages (desktop and phone).

Alternative without the CLI: open the folder in VS Code with the Salesforce Extensions, right-click `manifest/package.xml` and choose **Deploy Source in Manifest to Org**.

## Post-install configuration

1. **Account Contact Relationship → Roles**: add these picklist values:
   `Geschäftsführung`, `Anlageausschuss`, `Freigabe Finanzen`, `Fachliche Prüfung`, `Recht & Compliance`, `Rechtsberater`, `Investment Consultant`, `Vermittler`, `Beirat`, `Entscheider`
2. If Contact record types are used, enable the **Contact Category** values on each record type.
3. Optional **Account Type** values: `Law Firm`, `Investment Consultant`, `Introducer`.

## Grouping logic

- **Customer's advisers**: contact category or role `Rechtsberater`, `Investment Consultant`, `Dienstleister`.
- **Introducer**: category `Empfehlungsgeber` or role `Vermittler`. The relationship *start date* is shown as "introduced MM/YYYY".
- **Decision maker (★)**: role `Geschäftsführung`, `Anlageausschuss`, `Freigabe Finanzen`, `Entscheider` (English decision-maker roles also count). The action menu can toggle this.
- All other contacts of the customer are grouped as **team / specialist level**.
- Last contact and history are based on completed tasks (excluding list emails) and past events, ordered by **activity date**.
