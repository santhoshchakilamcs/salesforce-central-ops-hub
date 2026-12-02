import { LightningElement, wire } from 'lwc';
import getRequests from '@salesforce/apex/OpsRequestQueueController.getRequests';
import getStatusSummary from '@salesforce/apex/OpsRequestQueueController.getStatusSummary';

const COLUMNS = [
    { label: 'Title', fieldName: 'Name', type: 'text' },
    { label: 'Type', fieldName: 'Request_Type__c', type: 'text' },
    { label: 'Priority', fieldName: 'Priority__c', type: 'text' },
    { label: 'Status', fieldName: 'Status__c', type: 'text' },
    { label: 'Due Date', fieldName: 'Due_Date__c', type: 'date' },
    { label: 'Score', fieldName: 'Priority_Score__c', type: 'number' },
    { label: 'Routed To', fieldName: 'Routed_Department__c', type: 'text' }
];

const FILTER_OPTIONS = [
    'Open',
    'New',
    'Triaged',
    'In Design',
    'In Development',
    'In Review',
    'Deployed',
    'Closed',
    'Rejected'
].map((value) => ({ label: value, value }));

export default class OpsRequestQueue extends LightningElement {
    statusFilter = 'Open';
    columns = COLUMNS;
    filterOptions = FILTER_OPTIONS;

    @wire(getRequests, { statusFilter: '$statusFilter' })
    wiredRequests;

    @wire(getStatusSummary)
    wiredSummary;

    get rows() {
        return this.wiredRequests.data ? this.wiredRequests.data : [];
    }

    get summary() {
        return this.wiredSummary.data ? this.wiredSummary.data : null;
    }

    get error() {
        return this.wiredRequests.error || this.wiredSummary.error;
    }

    get isEmpty() {
        return !this.error && this.rows.length === 0;
    }

    handleFilterChange(event) {
        this.statusFilter = event.detail.value;
    }
}
