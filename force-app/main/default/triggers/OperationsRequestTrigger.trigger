trigger OperationsRequestTrigger on Operations_Request__c (before insert, before update) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            OperationsRequestTriggerHandler.onBeforeInsert(Trigger.new);
        }
        if (Trigger.isUpdate) {
            OperationsRequestTriggerHandler.onBeforeUpdate(Trigger.new, Trigger.oldMap);
        }
    }
}
