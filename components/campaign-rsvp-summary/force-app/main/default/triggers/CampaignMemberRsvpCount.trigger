trigger CampaignMemberRsvpCount on CampaignMember (after insert, after update, after delete, after undelete) {
    Set<Id> ids = new Set<Id>();
    for (CampaignMember m : (Trigger.isDelete ? Trigger.old : Trigger.new)) { ids.add(m.CampaignId); }
    if (Trigger.isUpdate) { for (CampaignMember m : Trigger.old) { ids.add(m.CampaignId); } }
    CampaignRsvpCounter.recalc(ids);
}
