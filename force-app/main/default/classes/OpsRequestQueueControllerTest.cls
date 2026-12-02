/**
 * Tests for OpsRequestQueueController, the Apex behind the opsRequestQueue
 * Lightning Web Component. Runs real queries against inserted records.
 */
@isTest
private class OpsRequestQueueControllerTest {

    private static void insertRequests() {
        insert new List<Operations_Request__c>{
            new Operations_Request__c(
                Name = 'Triage item one', Request_Type__c = 'Feature Request',
                Status__c = 'Triaged', Priority__c = 'High', Business_Value__c = 'High'
            ),
            new Operations_Request__c(
                Name = 'Triage item two', Request_Type__c = 'Bug / Issue',
                Status__c = 'Triaged', Priority__c = 'Low', Business_Value__c = 'Low'
            ),
            new Operations_Request__c(
                Name = 'New item', Request_Type__c = 'Data Request',
                Status__c = 'New', Priority__c = 'Medium', Business_Value__c = 'Medium'
            ),
            new Operations_Request__c(
                Name = 'Closed item', Request_Type__c = 'Process Improvement',
                Status__c = 'Closed', Priority__c = 'Medium', Business_Value__c = 'Medium',
                Resolution_Notes__c = 'Done.'
            )
        };
    }

    @isTest
    static void testGetRequestsOpenFilter() {
        insertRequests();

        List<Operations_Request__c> open = OpsRequestQueueController.getRequests('Open');
        System.assertEquals(3, open.size(), 'Open means everything not Closed or Rejected.');
        // Most urgent first: the High-priority triaged item scores highest.
        System.assertEquals('Triage item one', open[0].Name, 'Highest priority score comes first.');

        List<Operations_Request__c> triaged = OpsRequestQueueController.getRequests('Triaged');
        System.assertEquals(2, triaged.size(), 'Filtering to Triaged returns the two triaged requests.');

        List<Operations_Request__c> blank = OpsRequestQueueController.getRequests(null);
        System.assertEquals(3, blank.size(), 'A blank filter behaves like Open.');
    }

    @isTest
    static void testGetStatusSummary() {
        insertRequests();

        List<OpsRequestQueueController.StatusCount> summary =
            OpsRequestQueueController.getStatusSummary();
        Map<String, Integer> byStatus = new Map<String, Integer>();
        for (OpsRequestQueueController.StatusCount row : summary) {
            byStatus.put(row.status, row.requestCount);
        }
        System.assertEquals(3, byStatus.size(), 'Three statuses are represented.');
        System.assertEquals(2, byStatus.get('Triaged'), 'Two requests are Triaged.');
        System.assertEquals(1, byStatus.get('New'), 'One request is New.');
        System.assertEquals(1, byStatus.get('Closed'), 'One request is Closed.');
    }
}
