/**
 * Trigger logic for Operations Request records. The trigger itself only
 * delegates here so the logic stays testable without firing DML.
 */
public with sharing class OperationsRequestTriggerHandler {

    /**
     * Runs before insert. Fills in defaults for anything the user left
     * blank, routes the request to a department, and computes the first
     * priority score.
     */
    public static void onBeforeInsert(List<Operations_Request__c> newRequests) {
        for (Operations_Request__c req : newRequests) {
            if (String.isBlank(req.Status__c)) {
                req.Status__c = 'New';
            }
            if (String.isBlank(req.Priority__c)) {
                req.Priority__c = 'Medium';
            }
            if (String.isBlank(req.Business_Value__c)) {
                req.Business_Value__c = 'Medium';
            }
            req.Routed_Department__c =
                OperationsRequestService.getRoutedDepartment(req.Request_Type__c);
            req.Priority_Score__c =
                OperationsRequestService.calculatePriorityScore(req);
        }
    }

    /**
     * Runs before update. Blocks status changes that are not allowed
     * transitions, and recalculates the priority score when any input to
     * the score changes.
     */
    public static void onBeforeUpdate(
        List<Operations_Request__c> newRequests,
        Map<Id, Operations_Request__c> oldRequests
    ) {
        for (Operations_Request__c req : newRequests) {
            Operations_Request__c oldReq = oldRequests.get(req.Id);
            if (oldReq == null) {
                continue;
            }
            if (req.Status__c != oldReq.Status__c &&
                !OperationsRequestService.isValidTransition(oldReq.Status__c, req.Status__c)
            ) {
                req.Status__c.addError(
                    'Cannot move an Operations Request from ' + oldReq.Status__c +
                    ' to ' + req.Status__c + '.'
                );
            }
            if (req.Priority__c != oldReq.Priority__c ||
                req.Business_Value__c != oldReq.Business_Value__c ||
                req.Due_Date__c != oldReq.Due_Date__c
            ) {
                req.Priority_Score__c =
                    OperationsRequestService.calculatePriorityScore(req);
            }
        }
    }
}
