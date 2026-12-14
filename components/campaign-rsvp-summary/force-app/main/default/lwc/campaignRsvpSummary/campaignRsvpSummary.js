import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import getSummary from '@salesforce/apex/CampaignRsvpSummaryController.getSummary';

const STYLE = {
    yes: { icon: 'utility:success', variant: 'success', bar: 'bar bar_yes' },
    no: { icon: 'utility:close', variant: 'error', bar: 'bar bar_no' },
    open: { icon: 'utility:clock', variant: 'warning', bar: 'bar bar_open' },
    other: { icon: 'utility:chat', variant: '', bar: 'bar bar_other' },
    notsent: { icon: 'utility:email', variant: '', bar: 'bar bar_notsent' }
};

export default class CampaignRsvpSummary extends NavigationMixin(LightningElement) {
    @api recordId;
    wired;
    data;
    error;

    @wire(getSummary, { campaignId: '$recordId' })
    handle(result) {
        this.wired = result;
        if (result.data) { this.data = result.data; this.error = undefined; }
        else if (result.error) { this.error = result.error; this.data = undefined; }
    }

    get isLoading() { return !this.data && !this.error; }
    get invited() { return this.data ? this.data.invited : 0; }
    get showParentHint() { return this.data && this.data.campaignId !== this.recordId; }
    get rate() {
        if (!this.data || !this.data.invited) return '0 %';
        return Math.round((this.data.responded / this.data.invited) * 100) + ' %';
    }
    get rateLabel() { return `${this.data ? this.data.responded : 0} von ${this.invited} haben geantwortet`; }

    get tiles() {
        if (!this.data) return [];
        const total = this.data.invited || 1;
        return this.data.buckets.map((b) => {
            const st = STYLE[b.key] || STYLE.other;
            const pct = Math.round((b.count / total) * 100);
            return {
                ...b,
                icon: st.icon,
                variant: st.variant,
                barClass: st.bar,
                barStyle: `width:${pct}%`,
                pct: `${pct} %`,
                hasLink: !!b.sublistId,
                tileClass: 'tile slds-box slds-box_x-small' + (b.sublistId ? ' tile_link' : ''),
                linkTitle: b.sublistId ? `Teilliste „${b.label}“ öffnen` : b.label
            };
        });
    }
    get segments() { return this.tiles.filter((t) => t.count > 0); }

    openSublist(event) {
        const id = event.currentTarget.dataset.id;
        if (!id) return;
        this[NavigationMixin.Navigate]({ type: 'standard__recordPage', attributes: { recordId: id, actionName: 'view' } });
    }
    openParent() {
        this[NavigationMixin.Navigate]({ type: 'standard__recordPage', attributes: { recordId: this.data.campaignId, actionName: 'view' } });
    }
    refresh() { refreshApex(this.wired); }
}
