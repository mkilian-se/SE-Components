@isTest
private class CampaignRsvpSummaryControllerTest {
    @isTest
    static void summaryFromParentAndChild() {
        Campaign p = new Campaign(Name = 'Event', IsActive = true);
        insert p;
        Campaign child = new Campaign(Name = 'Event – Zugesagt', ParentId = p.Id, IsActive = true);
        Campaign child2 = new Campaign(Name = 'Event – Abgesagt', ParentId = p.Id, IsActive = true);
        Campaign child3 = new Campaign(Name = 'Event – Keine Antwort', ParentId = p.Id, IsActive = true);
        insert new List<Campaign>{ child, child2, child3 };
        List<String> labels = new List<String>{ 'Zugesagt', 'Abgesagt', 'Eingeladen', 'Nicht versendet', 'Geantwortet' };
        List<CampaignMemberStatus> sts = new List<CampaignMemberStatus>();
        Integer i = 10;
        for (String l : labels) { sts.add(new CampaignMemberStatus(CampaignId = p.Id, Label = l, SortOrder = i++, HasResponded = (l == 'Zugesagt' || l == 'Abgesagt' || l == 'Geantwortet'))); }
        insert sts;
        List<Contact> cs = new List<Contact>();
        for (Integer j = 0; j < 5; j++) { cs.add(new Contact(LastName = 'C' + j)); }
        insert cs;
        List<CampaignMember> ms = new List<CampaignMember>();
        for (Integer j = 0; j < 5; j++) { ms.add(new CampaignMember(CampaignId = p.Id, ContactId = cs[j].Id, Status = labels[j])); }
        insert ms;
        Test.startTest();
        CampaignRsvpSummaryController.Summary s = CampaignRsvpSummaryController.getSummary(p.Id);
        CampaignRsvpSummaryController.Summary s2 = CampaignRsvpSummaryController.getSummary(child.Id);
        Test.stopTest();
        System.assertEquals(5, s.invited);
        System.assertEquals(3, s.responded);
        System.assertEquals(5, s.buckets.size());
        System.assertEquals(child.Id, s.buckets[0].sublistId);
        System.assertEquals(p.Id, s2.campaignId);
    }
}
