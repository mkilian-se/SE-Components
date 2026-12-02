import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getNetwork from '@salesforce/apex/InvestorRelationshipController.getNetwork';
import toggleDecisionMaker from '@salesforce/apex/InvestorRelationshipController.toggleDecisionMaker';
import ActivityModal from 'c/investorActivityModal';

const KIND_ICON = { 'Anruf': 'utility:call', 'E-Mail': 'utility:email', 'Termin': 'utility:event', 'Aufgabe': 'utility:task' };

const ROLE_DE = {
    'Decision Maker': 'Entscheider', 'Economic Decision Maker': 'Freigabe Finanzen', 'Economic Buyer': 'Freigabe Finanzen',
    'Influencer': 'Fachliche Prüfung', 'Evaluator': 'Prüfung', 'Technical Buyer': 'Fachliche Prüfung',
    'Executive Sponsor': 'Sponsor', 'Business User': 'Ansprechpartner', 'Other': 'Sonstiges'
};
const de = (r) => ROLE_DE[r] || r;
const dateFmt = new Intl.DateTimeFormat('de-DE', { day: '2-digit', month: '2-digit', year: 'numeric' });
const toDate = (d) => { const [y, m, day] = d.split('-').map(Number); return new Date(y, m - 1, day); };
const fmt = (d) => (d ? dateFmt.format(toDate(d)) : null);
const monthYear = (d) => { if (!d) return null; const [y, m] = d.split('-'); return `${m}/${y}`; };
const STALE_DAYS = 90;
const initialsOf = (n) => (n || '?').replace(/^(Dr\.|Prof\.)\s*/, '').split(' ').filter(Boolean).slice(0, 2).map((w) => w[0]).join('').toUpperCase();

export default class InvestorRelationshipMap extends NavigationMixin(LightningElement) {
    @api recordId;
    data;
    error;
    wiredResult;
    openKey;

    @wire(getNetwork, { recordId: '$recordId' })
    wired(result) {
        this.wiredResult = result;
        if (result.data) { this.data = result.data; this.error = undefined; }
        else if (result.error) { this.error = result.error; this.data = undefined; }
    }

    get isLoading() { return !this.data && !this.error; }
    get isAccount() { return this.data?.mode === 'account'; }
    get isContact() { return this.data?.mode === 'contact'; }
    get errorMessage() { return this.error?.body?.message || 'Investor Relationship Map konnte nicht geladen werden.'; }

    decorate(list, lane) {
        return (list || []).map((p) => {
            const roles = (p.roles || []).map(de);
            const last = p.lastActivityDate ? toDate(p.lastActivityDate) : null;
            const stale = last ? (Date.now() - last.getTime()) / 86400000 > STALE_DAYS : false;
            const others = (p.alsoConnected || []).map((l) => ({
                key: p.contactId + l.accountId, id: l.accountId, name: l.name,
                role: (l.roles || []).filter((r) => !(p.roles || []).includes(r)).map(de).join(', ')
            }));
            const acts = (p.activities || []).map((a) => ({ ...a, key: a.id, icon: KIND_ICON[a.kind] || 'utility:task', dateLabel: fmt(a.activityDate) }));
            const isRef = lane === 'ref';
            const actKey = 'act' + lane + p.contactId;
            const othKey = 'oth' + lane + p.contactId;
            let othersLabel = null;
            if (others.length) {
                othersLabel = lane === 'team'
                    ? (others.length === 1 ? `Auch: ${others[0].name}${others[0].role ? ' (' + others[0].role + ')' : ''}` : `${others.length} weitere Verbindungen`)
                    : `${others.length} ${others.length === 1 ? 'weiterer Kunde' : 'weitere Kunden'}`;
            }
            return {
                ...p,
                key: lane + p.contactId,
                initials: initialsOf(p.name),
                roleBadges: roles.map((r) => ({ key: p.contactId + r, label: r })),
                subtitle: [p.title, p.organisation].filter(Boolean).join(' · '),
                lastLine: last ? `${fmt(p.lastActivityDate)} · ${p.lastActivityBy}` : 'Noch kein Kontakt',
                hasActs: acts.length > 0,
                noActs: acts.length === 0,
                actsTop: acts.slice(0, 3),
                actCount: acts.length,
                showAllLabel: `Alle ${acts.length} Aktivitäten anzeigen`,
                actKey, othKey,
                showActs: this.openKey === actKey && acts.length > 0,
                showOthers: this.openKey === othKey,
                stale,
                others, othersLabel, othersPopover: others.length > 1 || lane !== 'team',
                since: p.relationSince ? `${isRef ? 'Vermittelt' : 'Mandat seit'} ${monthYear(p.relationSince)}` : null,
                dmLabel: p.isDecisionMaker ? 'Markierung „Entscheider“ entfernen' : 'Als Entscheider markieren'
            };
        });
    }

    openPop(event) { this.openKey = event.currentTarget.dataset.key; }
    closePop() { this.openKey = undefined; }

    openHistory(event) {
        event.preventDefault();
        event.stopPropagation();
        const contactId = event.currentTarget.dataset.contact;
        const all = [...(this.data.investorTeam || []), ...(this.data.advisers || []), ...(this.data.referrers || [])];
        const person = all.find((x) => x.contactId === contactId);
        this.openKey = undefined;
        if (person) { ActivityModal.open({ size: 'small', personName: person.name, activities: person.activities || [] }); }
    }

    get lanes() {
        if (!this.isAccount) return [];
        const team = this.decorate(this.data.investorTeam, 'team');
        const lanes = [
            { key: 'team', title: 'Kunde', icon: 'standard:contact',
              groups: [
                  { key: 'dm', label: 'Entscheider', people: team.filter((p) => p.isDecisionMaker) },
                  { key: 'ex', label: 'Fachebene', people: team.filter((p) => !p.isDecisionMaker) }
              ] },
            { key: 'adv', title: 'Berater des Kunden', icon: 'standard:partners',
              groups: [{ key: 'a', people: this.decorate(this.data.advisers, 'adv') }] },
            { key: 'ref', title: 'Vermittler', icon: 'standard:lead',
              groups: [{ key: 'r', people: this.decorate(this.data.referrers, 'ref') }] }
        ];
        return lanes.map((l, i) => {
            const groups = l.groups.filter((g) => g.people.length).map((g) => ({ ...g, key: l.key + g.key, hasLabel: !!g.label }));
            const count = groups.reduce((s, g) => s + g.people.length, 0);
            return { ...l, groups, count: String(count), isEmpty: count === 0,
                     colClass: 'slds-col slds-size_1-of-1 slds-large-size_1-of-3 slds-p-horizontal_small' + (i > 0 ? ' lane-divider' : '') };
        });
    }

    get links() {
        if (!this.isContact) return [];
        const me = this.data.currentUser;
        return (this.data.accounts || []).map((l) => ({
            ...l,
            key: l.accountId,
            subtitle: [l.type, l.isDirect ? 'Arbeitgeber' : null, `Betreuung: ${l.ownerName}`].filter(Boolean).join(' · '),
            roleBadges: (l.roles || []).map((r) => ({ key: l.accountId + r, label: de(r) })),
            fundBadges: (l.funds || []).map((f) => ({ key: l.accountId + f, label: f })),
            lastLine: l.lastActivityDate ? `${fmt(l.lastActivityDate)} · ${l.lastActivityBy}` : null,
            lastTitle: l.lastActivitySubject || '',
            byColleague: l.ownerName && l.ownerName !== me
        }));
    }

    get statusLabel() {
        if (!this.isAccount || !this.data.customerStatus) return null;
        return this.data.funds && this.data.funds.length ? `${this.data.customerStatus} · ${this.data.funds.join(', ')}` : this.data.customerStatus;
    }
    get statusIcon() { return this.isExisting ? 'utility:success' : 'utility:target'; }
    get statusClass() { return this.isExisting ? 'slds-theme_success' : ''; }
    get isExisting() { return this.data?.customerStatus === 'Bestehender Investor'; }

    get colleagueHint() {
        const other = this.links.find((l) => l.byColleague);
        if (!other) return null;
        return `${other.ownerName} betreut ${other.name}` + (other.lastLine ? ` · letzter Kontakt ${other.lastLine}` : '');
    }

    // ---------- navigation & actions ----------
    openRecord(event) {
        event.preventDefault();
        const id = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({ type: 'standard__recordPage', attributes: { recordId: id, actionName: 'view' } });
    }

    handleAction(event) {
        const action = event.detail.value;
        const { contact, relation } = event.currentTarget.dataset;
        const accountId = this.isAccount ? this.recordId : undefined;
        if (action === 'email') {
            this[NavigationMixin.Navigate]({
                type: 'standard__quickAction',
                attributes: { apiName: 'Global.SendEmail' },
                state: { recordId: contact, defaultFieldValues: encodeDefaultFieldValues({ Subject: '' }) }
            });
        } else if (action === 'event') {
            this[NavigationMixin.Navigate]({
                type: 'standard__objectPage', attributes: { objectApiName: 'Event', actionName: 'new' },
                state: { defaultFieldValues: encodeDefaultFieldValues({ WhoId: contact, WhatId: accountId }) }
            });
        } else if (action === 'followup') {
            this[NavigationMixin.Navigate]({
                type: 'standard__objectPage', attributes: { objectApiName: 'Task', actionName: 'new' },
                state: { defaultFieldValues: encodeDefaultFieldValues({ Subject: 'Wiedervorlage', WhoId: contact, WhatId: accountId, Type: 'Other' }) }
            });
        } else if (action === 'open') {
            this[NavigationMixin.Navigate]({ type: 'standard__recordPage', attributes: { recordId: contact, actionName: 'view' } });
        } else if (action === 'dm') {
            toggleDecisionMaker({ relationId: relation })
                .then(() => refreshApex(this.wiredResult))
                .then(() => this.dispatchEvent(new ShowToastEvent({ title: 'Investor Relationship Map aktualisiert', variant: 'success' })))
                .catch((e) => this.dispatchEvent(new ShowToastEvent({ title: 'Fehler', message: e?.body?.message, variant: 'error' })));
        }
    }
}
