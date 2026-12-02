/**
 * Data for the opsRequestQueue Lightning Web Component: the request queue
 * itself and a count of open work by status for the summary strip.
 */
public with sharing class OpsRequestQueueController {

    /** One row of the status summary: a status and how many requests sit in it. */
    public class StatusCount {
        @AuraEnabled public String status;
        @AuraEnabled public Integer requestCount;

        public StatusCount(String status, Integer requestCount) {
            this.status = status;
            this.requestCount = requestCount;
        }
    }

    /**
     * Requests for the queue, most urgent first. Pass 'Open' (or nothing)
     * for every request that is not Closed or Rejected, or pass one status
     * name to filter to it. The filter is bound, never concatenated, so it
     * cannot change the shape of the query.
     */
    @AuraEnabled(cacheable=true)
    public static List<Operations_Request__c> getRequests(String statusFilter) {
        if (String.isBlank(statusFilter) || statusFilter == 'Open') {
            return [
                SELECT Id, Name, Request_Type__c, Priority__c, Status__c,
                    Business_Value__c, Due_Date__c, Priority_Score__c,
                    Routed_Department__c
                FROM Operations_Request__c
                WHERE Status__c NOT IN ('Closed', 'Rejected')
                ORDER BY Priority_Score__c DESC NULLS LAST, Due_Date__c ASC NULLS LAST
                LIMIT 50
            ];
        }
        return [
            SELECT Id, Name, Request_Type__c, Priority__c, Status__c,
                Business_Value__c, Due_Date__c, Priority_Score__c,
                Routed_Department__c
            FROM Operations_Request__c
            WHERE Status__c = :statusFilter
            ORDER BY Priority_Score__c DESC NULLS LAST, Due_Date__c ASC NULLS LAST
            LIMIT 50
        ];
    }

    /** How many requests sit in each status, for the summary strip. */
    @AuraEnabled(cacheable=true)
    public static List<StatusCount> getStatusSummary() {
        List<StatusCount> summary = new List<StatusCount>();
        for (AggregateResult row : [
            SELECT Status__c status, COUNT(Id) total
            FROM Operations_Request__c
            GROUP BY Status__c
            ORDER BY Status__c
        ]) {
            summary.add(new StatusCount(
                (String) row.get('status'),
                (Integer) row.get('total')
            ));
        }
        return summary;
    }
}
