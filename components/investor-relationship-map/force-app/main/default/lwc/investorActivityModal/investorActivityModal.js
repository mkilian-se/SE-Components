import { api } from 'lwc';
import LightningModal from 'lightning/modal';

const dateFmt = new Intl.DateTimeFormat('de-DE', { day: '2-digit', month: '2-digit', year: 'numeric' });
const fmt = (d) => { if (!d) return ''; const [y, m, day] = d.split('-').map(Number); return dateFmt.format(new Date(y, m - 1, day)); };
const ICON = { 'Anruf': 'standard:log_a_call', 'E-Mail': 'standard:email', 'Termin': 'standard:event', 'Aufgabe': 'standard:task' };

export default class InvestorActivityModal extends LightningModal {
    @api personName;
    @api activities = [];

    get heading() { return `Aktivitäten mit ${this.personName}`; }
    get hasItems() { return this.activities && this.activities.length > 0; }
    get items() {
        return (this.activities || []).map((a) => ({
            ...a,
            icon: ICON[a.kind] || 'standard:task',
            url: `/lightning/r/${a.id}/view`,
            dateLabel: fmt(a.activityDate)
        }));
    }
    handleClose() { this.close(); }
}
