/**
 * Tests for the Operations Request trigger and its handler, plus the two
 * validation rules the trigger works alongside. These tests run real DML
 * against the database.
 */
@isTest
private class OperationsRequestTriggerHandlerTest {

    private static Operations_Request__c buildRequest(String title, String type) {
        return new Operations_Request__c(
            Name = title,
            Request_Type__c = type,
            Status__c = 'New',
            Priority__c = 'Medium',
            Business_Value__c = 'Medium'
        );
    }

    @isTest
    static void testDefaultsAppliedOnInsert() {
        Operations_Request__c req = new Operations_Request__c(
            Name = 'Add depot capacity report',
            Request_Type__c = 'Feature Request'
        );
        insert req;

        Operations_Request__c saved = [
            SELECT Status__c, Priority__c, Business_Value__c,
                Routed_Department__c, Priority_Score__c
            FROM Operations_Request__c
            WHERE Id = :req.Id
        ];
        System.assertEquals('New', saved.Status__c, 'Status defaults to New.');
        System.assertEquals('Medium', saved.Priority__c, 'Priority defaults to Medium.');
        System.assertEquals('Medium', saved.Business_Value__c, 'Business value defaults to Medium.');
        System.assertEquals('Product', saved.Routed_Department__c, 'A feature request routes to Product.');
        System.assertEquals(Decimal.valueOf(40), saved.Priority_Score__c, 'Medium + Medium with no due date scores 40.');
    }

    @isTest
    static void testValidStatusTransition() {
        Operations_Request__c req = buildRequest('Fix sync lag', 'Bug / Issue');
        insert req;

        req.Status__c = 'Triaged';
        update req;

        Operations_Request__c saved = [
            SELECT Status__c FROM Operations_Request__c WHERE Id = :req.Id
        ];
        System.assertEquals('Triaged', saved.Status__c, 'New to Triaged is allowed.');
    }

    @isTest
    static void testInvalidStatusTransitionBlocked() {
        Operations_Request__c req = buildRequest('Skip the queue', 'Feature Request');
        insert req;

        req.Status__c = 'Deployed';
        try {
            update req;
            System.assert(false, 'Expected the invalid transition to fail.');
        } catch (DmlException e) {
            System.assert(
                e.getMessage().contains('Cannot move'),
                'The error should name the blocked move: ' + e.getMessage()
            );
        }
    }

    @isTest
    static void testPriorityScoreRecalculatedOnUpdate() {
        Operations_Request__c req = buildRequest('Urgent data fix', 'Data Request');
        req.Business_Value__c = 'High';
        insert req;
        // Medium 20 + High 30 = 50 on insert.
        Operations_Request__c inserted = [
            SELECT Priority_Score__c FROM Operations_Request__c WHERE Id = :req.Id
        ];
        System.assertEquals(Decimal.valueOf(50), inserted.Priority_Score__c, 'Insert scores Medium + High as 50.');

        req.Priority__c = 'Critical';
        update req;
        Operations_Request__c updated = [
            SELECT Priority_Score__c FROM Operations_Request__c WHERE Id = :req.Id
        ];
        System.assertEquals(Decimal.valueOf(70), updated.Priority_Score__c, 'Critical + High rescores to 70.');
    }

    @isTest
    static void testPastDueDateBlocked() {
        Operations_Request__c req = buildRequest('Late request', 'Process Improvement');
        req.Due_Date__c = Date.today().addDays(-1);
        try {
            insert req;
            System.assert(false, 'Expected the past due date to fail.');
        } catch (DmlException e) {
            System.assert(
                e.getMessage().contains('Due date cannot be in the past'),
                'The validation rule should fire: ' + e.getMessage()
            );
        }
    }

    @isTest
    static void testCloseRequiresResolutionNotes() {
        Operations_Request__c req = buildRequest('Ship the report', 'Feature Request');
        insert req;

        // Walk the full happy path to Deployed.
        for (String nextStatus : new List<String>{
            'Triaged', 'In Design', 'In Development', 'In Review', 'Deployed'
        }) {
            req.Status__c = nextStatus;
            update req;
        }

        req.Status__c = 'Closed';
        try {
            update req;
            System.assert(false, 'Expected closing without notes to fail.');
        } catch (DmlException e) {
            System.assert(
                e.getMessage().contains('Resolution notes are required'),
                'The validation rule should fire: ' + e.getMessage()
            );
        }

        req.Resolution_Notes__c = 'Report shipped and verified with the depot team.';
        update req;
        Operations_Request__c saved = [
            SELECT Status__c FROM Operations_Request__c WHERE Id = :req.Id
        ];
        System.assertEquals('Closed', saved.Status__c, 'With notes, closing succeeds.');
    }
}
