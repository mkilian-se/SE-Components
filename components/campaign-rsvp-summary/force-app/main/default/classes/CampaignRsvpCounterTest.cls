@isTest
private class CampaignRsvpCounterTest {
    @isTest
    static void countsByStatus() {
        Campaign p = new Campaign(Name = 'Count Event', IsActive = true);
        insert p;
        List<CampaignMemberStatus> sts = new List<CampaignMemberStatus>();
        Integer i = 10;
        for (String l : new List<String>{ 'Eingeladen', 'Zugesagt', 'Abgesagt' }) {
            sts.add(new CampaignMemberStatus(CampaignId = p.Id, Label = l, SortOrder = i++, HasResponded = (l != 'Eingeladen')));
        }
        insert sts;
        List<Contact> cs = new List<Contact>();
        for (Integer j = 0; j < 4; j++) { cs.add(new Contact(LastName = 'R' + j)); }
        insert cs;
        List<CampaignMember> ms = new List<CampaignMember>{
            new CampaignMember(CampaignId = p.Id, ContactId = cs[0].Id, Status = 'Zugesagt'),
            new CampaignMember(CampaignId = p.Id, ContactId = cs[1].Id, Status = 'Abgesagt'),
            new CampaignMember(CampaignId = p.Id, ContactId = cs[2].Id, Status = 'Eingeladen'),
            new CampaignMember(CampaignId = p.Id, ContactId = cs[3].Id, Status = 'Eingeladen') };
        Test.startTest();
        insert ms;
        ms[2].Status = 'Zugesagt';
        update ms[2];
        delete ms[3];
        Test.stopTest();
        Campaign c = [SELECT RSVP_Zusagen__c, RSVP_Absagen__c, RSVP_Offen__c FROM Campaign WHERE Id = :p.Id];
        System.assertEquals(2, c.RSVP_Zusagen__c);
        System.assertEquals(1, c.RSVP_Absagen__c);
        System.assertEquals(0, c.RSVP_Offen__c);
    }
}
