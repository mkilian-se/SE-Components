/** Schreibt die RSVP-Zahlen (Zusagen, Absagen, Keine Antwort) auf die Kampagne. */
public without sharing class CampaignRsvpCounter {
    public static void recalc(Set<Id> campaignIds) {
        campaignIds.remove(null);
        if (campaignIds.isEmpty()) { return; }
        Map<Id, Campaign> up = new Map<Id, Campaign>();
        for (Id c : campaignIds) { up.put(c, new Campaign(Id = c, RSVP_Zusagen__c = 0, RSVP_Absagen__c = 0, RSVP_Offen__c = 0)); }
        for (AggregateResult ar : [SELECT CampaignId cid, Status st, COUNT(Id) n FROM CampaignMember
                                   WHERE CampaignId IN :campaignIds GROUP BY CampaignId, Status]) {
            Campaign c = up.get((Id) ar.get('cid'));
            String st = (String) ar.get('st');
            Integer n = (Integer) ar.get('n');
            if (st == 'Zugesagt') { c.RSVP_Zusagen__c = n; }
            else if (st == 'Abgesagt') { c.RSVP_Absagen__c = n; }
            else if (st == 'Eingeladen') { c.RSVP_Offen__c = n; }
        }
        update up.values();
    }
}
