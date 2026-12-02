/**
 * Investor Relationship Map: decision makers / team, advisers and introducers of an investor,
 * built on standard objects (AccountContactRelation, Contact, Task, Event, Opportunity).
 */
public with sharing class InvestorRelationshipController {

    private static final Set<String> ADVISER = new Set<String>{ 'Rechtsberater', 'Investment Consultant', 'Dienstleister' };
    private static final Set<String> REFERRER = new Set<String>{ 'Empfehlungsgeber', 'Vermittler' };
    private static final Set<String> DECISION = new Set<String>{ 'Geschäftsführung', 'Anlageausschuss', 'Freigabe Finanzen', 'Entscheider', 'Decision Maker', 'Economic Decision Maker', 'Economic Buyer' };

    public class Person {
        @AuraEnabled public Id contactId;
        @AuraEnabled public Id relationId;
        @AuraEnabled public String name;
        @AuraEnabled public String title;
        @AuraEnabled public String category;
        @AuraEnabled public List<String> roles = new List<String>();
        @AuraEnabled public Boolean isDirect;
        @AuraEnabled public Boolean isDecisionMaker = false;
        @AuraEnabled public Integer rank = 9;
        @AuraEnabled public Date relationSince;
        @AuraEnabled public Boolean eventsOnly;
        @AuraEnabled public String email;
        @AuraEnabled public String phone;
        @AuraEnabled public String organisation;
        @AuraEnabled public Date lastActivityDate;
        @AuraEnabled public String lastActivitySubject;
        @AuraEnabled public String lastActivityBy;
        @AuraEnabled public List<Link> alsoConnected = new List<Link>();
        @AuraEnabled public List<Act> activities = new List<Act>();
    }

    public class Act {
        @AuraEnabled public Id id;
        @AuraEnabled public Date activityDate;
        @AuraEnabled public String subject;
        @AuraEnabled public String kind;
        @AuraEnabled public String ownerName;
        @AuraEnabled public String description;
    }

    public class Link {
        @AuraEnabled public Id accountId;
        @AuraEnabled public String name;
        @AuraEnabled public String type;
        @AuraEnabled public String ownerName;
        @AuraEnabled public List<String> roles = new List<String>();
        @AuraEnabled public Boolean isDirect;
        @AuraEnabled public List<String> funds = new List<String>();
        @AuraEnabled public String openDeal;
        @AuraEnabled public Date lastActivityDate;
        @AuraEnabled public String lastActivitySubject;
        @AuraEnabled public String lastActivityBy;
    }

    public class Network {
        @AuraEnabled public String mode;
        @AuraEnabled public String centerName;
        @AuraEnabled public String centerType;
        @AuraEnabled public String centerOwner;
        @AuraEnabled public String currentUser = UserInfo.getName();
        @AuraEnabled public String customerStatus;
        @AuraEnabled public List<String> funds = new List<String>();
        @AuraEnabled public List<Person> investorTeam = new List<Person>();
        @AuraEnabled public List<Person> advisers = new List<Person>();
        @AuraEnabled public List<Person> referrers = new List<Person>();
        @AuraEnabled public List<Link> accounts = new List<Link>();
    }

    private class Touch { Date d; String subject; String who; }

    @AuraEnabled(cacheable=true)
    public static Network getNetwork(Id recordId) {
        if (recordId == null) { return new Network(); }
        String objectName = recordId.getSObjectType().getDescribe().getName();
        return objectName == 'Contact' ? contactNetwork(recordId) : accountNetwork(recordId);
    }

    private static List<String> splitRoles(String roles) {
        return String.isBlank(roles) ? new List<String>() : roles.split(';');
    }

    // ---------- Investor (Account) view ----------
    private static Network accountNetwork(Id accountId) {
        Network n = new Network();
        n.mode = 'account';
        Account a = [SELECT Name, Type, Owner.Name FROM Account WHERE Id = :accountId];
        n.centerName = a.Name;
        n.centerType = a.Type;
        n.centerOwner = a.Owner.Name;
        for (Opportunity o : [SELECT Fund__r.Name FROM Opportunity WHERE AccountId = :accountId AND IsWon = true AND Fund__c != null ORDER BY CloseDate]) {
            String f = shortFund(o.Fund__r.Name);
            if (!n.funds.contains(f)) { n.funds.add(f); }
        }
        n.customerStatus = n.funds.isEmpty() ? 'Prospect' : 'Bestehender Investor';

        List<AccountContactRelation> rels = [
            SELECT Id, ContactId, Roles, IsDirect, StartDate, Contact.Name, Contact.Title, Contact.Email, Contact.Phone,
                   Contact.Contact_Category__c, Contact.Events_Only__c, Contact.Account.Name
            FROM AccountContactRelation
            WHERE AccountId = :accountId AND IsActive = true
            LIMIT 200
        ];
        Set<Id> contactIds = new Set<Id>();
        for (AccountContactRelation r : rels) { contactIds.add(r.ContactId); }
        Map<Id, List<Act>> acts = activitiesByContact(contactIds);

        Map<Id, List<Link>> other = new Map<Id, List<Link>>();
        for (AccountContactRelation r : [
                SELECT ContactId, AccountId, Account.Name, Account.Type, Roles
                FROM AccountContactRelation
                WHERE ContactId IN :contactIds AND AccountId != :accountId AND IsActive = true
                LIMIT 500]) {
            Link l = new Link();
            l.accountId = r.AccountId; l.name = r.Account.Name; l.type = r.Account.Type; l.roles = splitRoles(r.Roles);
            if (!other.containsKey(r.ContactId)) { other.put(r.ContactId, new List<Link>()); }
            other.get(r.ContactId).add(l);
        }

        for (AccountContactRelation r : rels) {
            Person p = new Person();
            p.contactId = r.ContactId;
            p.relationId = r.Id;
            p.name = r.Contact.Name;
            p.title = r.Contact.Title;
            p.category = r.Contact.Contact_Category__c;
            p.roles = splitRoles(r.Roles);
            p.isDirect = r.IsDirect;
            p.relationSince = r.StartDate;
            p.eventsOnly = r.Contact.Events_Only__c;
            p.email = r.Contact.Email;
            p.phone = r.Contact.Phone;
            p.organisation = r.IsDirect ? null : r.Contact.Account.Name;
            if (acts.containsKey(r.ContactId)) {
                p.activities = acts.get(r.ContactId);
                Act first = p.activities[0];
                p.lastActivityDate = first.activityDate; p.lastActivitySubject = first.subject; p.lastActivityBy = first.ownerName;
            }
            if (other.containsKey(r.ContactId)) {
                for (Link l : other.get(r.ContactId)) {
                    if (l.name != p.organisation) { p.alsoConnected.add(l); }
                }
            }
            Set<String> tags = new Set<String>(p.roles);
            if (p.category != null) { tags.add(p.category); }
            for (String d : DECISION) { if (tags.contains(d)) { p.isDecisionMaker = true; } }
            if (tags.contains('Geschäftsführung') || tags.contains('Entscheider')) { p.rank = 0; } else if (tags.contains('Anlageausschuss') || tags.contains('Decision Maker')) { p.rank = 1; } else if (p.isDecisionMaker) { p.rank = 2; } else if (tags.contains('Fachliche Prüfung') || tags.contains('Influencer')) { p.rank = 5; } else if (tags.contains('Recht & Compliance') || tags.contains('Evaluator')) { p.rank = 6; }
            Boolean isAdviser = false, isReferrer = false;
            for (String s : tags) {
                if (ADVISER.contains(s)) { isAdviser = true; }
                if (REFERRER.contains(s)) { isReferrer = true; }
            }
            if (isReferrer) { n.referrers.add(p); }
            else if (isAdviser) { n.advisers.add(p); }
            else { insertRanked(n.investorTeam, p); }
        }
        return n;
    }

    /** Entscheider-Markierung an der Beziehung setzen / entfernen (Rolle 'Entscheider'). */
    @AuraEnabled
    public static void toggleDecisionMaker(Id relationId) {
        AccountContactRelation r = [SELECT Id, Roles FROM AccountContactRelation WHERE Id = :relationId];
        List<String> roles = splitRoles(r.Roles);
        Set<String> decision = new Set<String>(DECISION);
        Boolean isDm = false;
        for (String x : roles) { if (decision.contains(x)) { isDm = true; } }
        List<String> out = new List<String>();
        if (isDm) {
            for (String x : roles) { if (!decision.contains(x)) { out.add(x); } }
        } else {
            out.addAll(roles);
            out.add('Entscheider');
        }
        r.Roles = String.join(out, ';');
        update r;
    }

    // ---------- Contact view ----------
    private static Network contactNetwork(Id contactId) {
        Network n = new Network();
        n.mode = 'contact';
        Contact c = [SELECT Name, Title, Owner.Name, Contact_Category__c FROM Contact WHERE Id = :contactId];
        n.centerName = c.Name;
        n.centerType = c.Contact_Category__c != null ? c.Contact_Category__c : c.Title;
        n.centerOwner = c.Owner.Name;

        List<AccountContactRelation> rels = [
            SELECT AccountId, Roles, IsDirect, Account.Name, Account.Type, Account.Owner.Name
            FROM AccountContactRelation
            WHERE ContactId = :contactId AND IsActive = true
            ORDER BY IsDirect DESC
            LIMIT 50
        ];
        Set<Id> accountIds = new Set<Id>();
        for (AccountContactRelation r : rels) { accountIds.add(r.AccountId); }

        Map<Id, List<String>> funds = new Map<Id, List<String>>();
        Map<Id, String> openDeal = new Map<Id, String>();
        for (Opportunity o : [
                SELECT AccountId, Name, StageName, IsWon, IsClosed, Fund__r.Name
                FROM Opportunity WHERE AccountId IN :accountIds
                ORDER BY CloseDate DESC LIMIT 500]) {
            String fund = o.Fund__r != null ? shortFund(o.Fund__r.Name) : o.Name;
            if (o.IsWon) {
                if (!funds.containsKey(o.AccountId)) { funds.put(o.AccountId, new List<String>()); }
                if (!funds.get(o.AccountId).contains(fund)) { funds.get(o.AccountId).add(fund); }
            } else if (!o.IsClosed && !openDeal.containsKey(o.AccountId)) {
                openDeal.put(o.AccountId, fund + ' · ' + o.StageName);
            }
        }
        Map<Id, Touch> touches = lastTouchByAccount(accountIds);

        for (AccountContactRelation r : rels) {
            Link l = new Link();
            l.accountId = r.AccountId;
            l.name = r.Account.Name;
            l.type = r.Account.Type;
            l.ownerName = r.Account.Owner.Name;
            l.roles = splitRoles(r.Roles);
            l.isDirect = r.IsDirect;
            l.funds = funds.containsKey(r.AccountId) ? funds.get(r.AccountId) : new List<String>();
            l.openDeal = openDeal.get(r.AccountId);
            Touch t = touches.get(r.AccountId);
            if (t != null) { l.lastActivityDate = t.d; l.lastActivitySubject = t.subject; l.lastActivityBy = t.who; }
            n.accounts.add(l);
        }
        return n;
    }

    // Last real interaction (completed task or past event), by activity date - not by completion date.
    // Alle echten Interaktionen pro Kontakt (abgeschlossene Aufgaben, vergangene Termine), neueste zuerst, max. 25.
    private static Map<Id, List<Act>> activitiesByContact(Set<Id> contactIds) {
        Map<Id, List<Act>> res = new Map<Id, List<Act>>();
        if (contactIds.isEmpty()) { return res; }
        Date today = Date.today();
        List<Act> all = new List<Act>();
        Map<Id, Id> whoOf = new Map<Id, Id>();
        for (Event e : [SELECT Id, WhoId, ActivityDate, Subject, Type, Owner.Name, Description FROM Event
                        WHERE WhoId IN :contactIds AND ActivityDate <= :today ORDER BY ActivityDate DESC LIMIT 1000]) {
            Act a = act(e.Id, e.ActivityDate, e.Subject, e.Type == 'Call' ? 'Anruf' : 'Termin', e.Owner.Name, e.Description);
            all.add(a); whoOf.put(e.Id, e.WhoId);
        }
        for (Task t : [SELECT Id, WhoId, ActivityDate, Subject, TaskSubtype, Owner.Name, Description FROM Task
                       WHERE WhoId IN :contactIds AND IsClosed = true AND ActivityDate <= :today AND TaskSubtype != 'ListEmail'
                       ORDER BY ActivityDate DESC LIMIT 1000]) {
            String kind = t.TaskSubtype == 'Call' ? 'Anruf' : (t.TaskSubtype == 'Email' ? 'E-Mail' : 'Aufgabe');
            Act a = act(t.Id, t.ActivityDate, t.Subject, kind, t.Owner.Name, t.Description);
            all.add(a); whoOf.put(t.Id, t.WhoId);
        }
        // sort by date desc (simple insertion into per-contact lists)
        for (Act a : all) {
            Id who = whoOf.get(a.id);
            if (!res.containsKey(who)) { res.put(who, new List<Act>()); }
            List<Act> l = res.get(who);
            Integer i = 0;
            while (i < l.size() && l[i].activityDate >= a.activityDate) { i++; }
            if (i >= l.size()) { l.add(a); } else { l.add(i, a); }
        }
        for (Id k : res.keySet()) {
            List<Act> l = res.get(k);
            while (l.size() > 25) { l.remove(l.size() - 1); }
        }
        return res;
    }

    private static Act act(Id id, Date d, String subject, String kind, String owner, String descr) {
        Act a = new Act();
        a.id = id; a.activityDate = d; a.subject = subject; a.kind = kind; a.ownerName = owner;
        a.description = descr == null ? null : descr.abbreviate(280);
        return a;
    }

    private static Map<Id, Touch> lastTouchByAccount(Set<Id> accountIds) {
        Map<Id, Touch> res = new Map<Id, Touch>();
        if (accountIds.isEmpty()) { return res; }
        Date today = Date.today();
        for (Event e : [SELECT AccountId, ActivityDate, Subject, Owner.Name FROM Event
                        WHERE AccountId IN :accountIds AND ActivityDate <= :today
                        ORDER BY ActivityDate DESC LIMIT 1000]) {
            keep(res, e.AccountId, e.ActivityDate, e.Subject, e.Owner.Name);
        }
        for (Task t : [SELECT AccountId, ActivityDate, Subject, Owner.Name FROM Task
                       WHERE AccountId IN :accountIds AND IsClosed = true AND ActivityDate <= :today AND TaskSubtype != 'ListEmail'
                       ORDER BY ActivityDate DESC LIMIT 1000]) {
            keep(res, t.AccountId, t.ActivityDate, t.Subject, t.Owner.Name);
        }
        return res;
    }

    private static void insertRanked(List<Person> people, Person p) {
        Integer i = 0;
        while (i < people.size() && people[i].rank <= p.rank) { i++; }
        if (i >= people.size()) { people.add(p); } else { people.add(i, p); }
    }

    private static void keep(Map<Id, Touch> res, Id key, Date d, String subject, String who) {
        if (key == null || d == null) { return; }
        Touch cur = res.get(key);
        if (cur == null || d > cur.d) {
            Touch t = new Touch(); t.d = d; t.subject = subject; t.who = who;
            res.put(key, t);
        }
    }

    // Shortens long fund names to their "Fund X" part, e.g. "Acme Infrastructure Debt Fund IV" -> "Fund IV".
    @TestVisible
    private static String shortFund(String name) {
        if (String.isBlank(name)) { return name; }
        Integer i = name.lastIndexOf('Fund ');
        return i > 0 ? name.substring(i) : name;
    }
}
