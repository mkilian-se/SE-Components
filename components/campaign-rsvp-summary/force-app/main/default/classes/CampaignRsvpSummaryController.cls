/** RSVP-Übersicht für Investoren-Events: zählt Mitglieder der Hauptkampagne nach Status und liefert die Teillisten. */
public with sharing class CampaignRsvpSummaryController {
    public class Bucket {
        @AuraEnabled public String key;
        @AuraEnabled public String label;
        @AuraEnabled public Integer count = 0;
        @AuraEnabled public Id sublistId;
        Bucket(String k, String l) { key = k; label = l; }
    }
    public class Summary {
        @AuraEnabled public Id campaignId;
        @AuraEnabled public String campaignName;
        @AuraEnabled public Integer invited = 0;
        @AuraEnabled public Integer responded = 0;
        @AuraEnabled public List<Bucket> buckets = new List<Bucket>();
    }

    @AuraEnabled(cacheable=true)
    public static Summary getSummary(Id campaignId) {
        Campaign c = [SELECT Id, Name, ParentId, Parent.Name FROM Campaign WHERE Id = :campaignId];
        Id parentId = c.ParentId != null ? c.ParentId : c.Id;
        Summary s = new Summary();
        s.campaignId = parentId;
        s.campaignName = c.ParentId != null ? c.Parent.Name : c.Name;

        Bucket yes = new Bucket('yes', 'Zugesagt');
        Bucket no = new Bucket('no', 'Abgesagt');
        Bucket open = new Bucket('open', 'Keine Antwort');
        Bucket other = new Bucket('other', 'Geantwortet');
        Bucket notSent = new Bucket('notsent', 'Nicht versendet');

        for (AggregateResult ar : [SELECT Status st, COUNT(Id) n FROM CampaignMember WHERE CampaignId = :parentId GROUP BY Status]) {
            String st = (String) ar.get('st');
            Integer n = (Integer) ar.get('n');
            s.invited += n;
            if (st == 'Zugesagt') { yes.count += n; }
            else if (st == 'Abgesagt') { no.count += n; }
            else if (st == 'Eingeladen') { open.count += n; }
            else if (st == 'Nicht versendet') { notSent.count += n; }
            else { other.count += n; }
        }
        s.responded = yes.count + no.count + other.count;

        for (Campaign k : [SELECT Id, Name FROM Campaign WHERE ParentId = :parentId]) {
            if (k.Name.endsWith('Zugesagt')) { yes.sublistId = k.Id; }
            else if (k.Name.endsWith('Abgesagt')) { no.sublistId = k.Id; }
            else if (k.Name.endsWith('Keine Antwort')) { open.sublistId = k.Id; }
        }
        s.buckets.add(yes);
        s.buckets.add(no);
        s.buckets.add(open);
        if (other.count > 0) { s.buckets.add(other); }
        if (notSent.count > 0) { s.buckets.add(notSent); }
        return s;
    }
}
