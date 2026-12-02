@isTest
private class InvestorRelationshipControllerTest {
    @TestSetup
    static void setup() {
        Account inv = new Account(Name = 'Test Family Office', Type = 'Family Office');
        Account law = new Account(Name = 'Test Kanzlei', Type = 'Law Firm');
        Account other = new Account(Name = 'Other Investor', Type = 'Pension Fund');
        insert new List<Account>{ inv, law, other };
        Contact dm = new Contact(LastName = 'Entscheider', AccountId = inv.Id, Contact_Category__c = 'Investor');
        Contact lawyer = new Contact(LastName = 'Anwalt', AccountId = law.Id, Contact_Category__c = 'Rechtsberater', Events_Only__c = true);
        Contact ref = new Contact(LastName = 'Empfehler', AccountId = law.Id, Contact_Category__c = 'Empfehlungsgeber');
        Contact team = new Contact(LastName = 'Analyst', AccountId = inv.Id);
        insert new List<Contact>{ dm, lawyer, ref, team };
        AccountContactRelation direct = [SELECT Id FROM AccountContactRelation WHERE ContactId = :dm.Id AND AccountId = :inv.Id];
        direct.Roles = 'Decision Maker';
        update direct;
        insert new List<AccountContactRelation>{
            new AccountContactRelation(AccountId = inv.Id, ContactId = lawyer.Id),
            new AccountContactRelation(AccountId = other.Id, ContactId = lawyer.Id),
            new AccountContactRelation(AccountId = inv.Id, ContactId = ref.Id)
        };
        insert new Opportunity(Name = 'Won', AccountId = inv.Id, StageName = 'Committed Won', CloseDate = Date.today().addDays(-30), Amount = 1);
        insert new Opportunity(Name = 'Open', AccountId = inv.Id, StageName = 'Prospect', CloseDate = Date.today().addDays(30), Amount = 1);
        insert new Task(Subject = 'Call', WhoId = dm.Id, WhatId = inv.Id, Status = 'Completed', ActivityDate = Date.today().addDays(-3));
        insert new Event(Subject = 'Meeting', WhoId = dm.Id, WhatId = inv.Id, StartDateTime = Datetime.now().addDays(-1), EndDateTime = Datetime.now().addDays(-1).addHours(1));
    }

    @isTest
    static void accountView() {
        Account inv = [SELECT Id FROM Account WHERE Name = 'Test Family Office'];
        Test.startTest();
        InvestorRelationshipController.Network n = InvestorRelationshipController.getNetwork(inv.Id);
        Test.stopTest();
        System.assertEquals('account', n.mode);
        System.assertEquals('Prospect', n.customerStatus);
        System.assertEquals(2, n.investorTeam.size());
        System.assertEquals(true, n.investorTeam[0].isDecisionMaker);
        System.assertNotEquals(null, n.investorTeam[0].lastActivityDate);
        System.assertEquals(2, n.investorTeam[0].activities.size());
        System.assertEquals(1, n.advisers.size());
        System.assertEquals(1, n.advisers[0].alsoConnected.size());
        System.assertEquals(1, n.referrers.size());
        Id rel = n.investorTeam[1].relationId;
        InvestorRelationshipController.toggleDecisionMaker(rel);
        System.assert([SELECT Roles FROM AccountContactRelation WHERE Id = :rel].Roles.contains('Entscheider'));
        InvestorRelationshipController.toggleDecisionMaker(rel);
        System.assertEquals(null, [SELECT Roles FROM AccountContactRelation WHERE Id = :rel].Roles);
    }

    @isTest
    static void contactView() {
        Contact lawyer = [SELECT Id FROM Contact WHERE LastName = 'Anwalt'];
        Contact dm = [SELECT Id FROM Contact WHERE LastName = 'Entscheider'];
        Test.startTest();
        InvestorRelationshipController.Network n = InvestorRelationshipController.getNetwork(lawyer.Id);
        InvestorRelationshipController.Network n2 = InvestorRelationshipController.getNetwork(dm.Id);
        InvestorRelationshipController.Network n3 = InvestorRelationshipController.getNetwork(null);
        Test.stopTest();
        System.assertEquals('contact', n.mode);
        System.assertEquals(3, n.accounts.size());
        System.assertEquals(1, n2.accounts.size());
        System.assertEquals(1, n2.accounts[0].funds.size());
        System.assertNotEquals(null, n2.accounts[0].openDeal);
        System.assertNotEquals(null, n2.accounts[0].lastActivityDate);
        System.assertEquals(null, n3.mode);
    }

    @isTest
    static void shortFundName() {
        System.assertEquals('Fund IV', InvestorRelationshipController.shortFund('Acme Infrastructure Debt Fund IV'));
        System.assertEquals('Fund III', InvestorRelationshipController.shortFund('Fund III'));
        System.assertEquals('Growth Pool', InvestorRelationshipController.shortFund('Growth Pool'));
        System.assertEquals(null, InvestorRelationshipController.shortFund(null));
    }
}
