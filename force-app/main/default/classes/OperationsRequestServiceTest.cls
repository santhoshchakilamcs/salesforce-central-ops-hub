/**
 * Tests for OperationsRequestService. All routing, scoring, and transition
 * rules are pure logic, so these tests build records in memory and never
 * need DML except for the team rollup, which inserts two Team records.
 */
@isTest
private class OperationsRequestServiceTest {

    // Routing: request type decides the department.

    @isTest
    static void testRouteFeatureRequestToProduct() {
        System.assertEquals(
            'Product',
            OperationsRequestService.getRoutedDepartment('Feature Request'),
            'Feature requests go to Product.'
        );
    }

    @isTest
    static void testRouteBugToEngineering() {
        System.assertEquals(
            'Engineering',
            OperationsRequestService.getRoutedDepartment('Bug / Issue'),
            'Bugs go to Engineering.'
        );
    }

    @isTest
    static void testRouteIntegrationToEngineering() {
        System.assertEquals(
            'Engineering',
            OperationsRequestService.getRoutedDepartment('Integration'),
            'Integration work goes to Engineering.'
        );
    }

    @isTest
    static void testRouteProcessImprovementToOperations() {
        System.assertEquals(
            'Operations',
            OperationsRequestService.getRoutedDepartment('Process Improvement'),
            'Process improvements stay with Operations.'
        );
    }

    @isTest
    static void testRouteDataRequestToData() {
        System.assertEquals(
            'Data',
            OperationsRequestService.getRoutedDepartment('Data Request'),
            'Data questions go to Data.'
        );
    }

    @isTest
    static void testRouteUnknownTypeToOperations() {
        System.assertEquals(
            'Operations',
            OperationsRequestService.getRoutedDepartment('Something Else'),
            'Unknown types fall back to Operations.'
        );
        System.assertEquals(
            'Operations',
            OperationsRequestService.getRoutedDepartment(null),
            'A blank type falls back to Operations.'
        );
    }

    // Priority score: priority (max 40) + business value (max 30) + due-date urgency (max 30).

    @isTest
    static void testScoreCriticalHighDueSoon() {
        Operations_Request__c req = new Operations_Request__c(
            Priority__c = 'Critical',
            Business_Value__c = 'High',
            Due_Date__c = Date.today().addDays(3)
        );
        // 40 + 30 + 20 (due within 7 days) = 90
        System.assertEquals(90, OperationsRequestService.calculatePriorityScore(req));
    }

    @isTest
    static void testScoreLowLowNoDueDate() {
        Operations_Request__c req = new Operations_Request__c(
            Priority__c = 'Low',
            Business_Value__c = 'Low'
        );
        // 10 + 10 + 0 (no due date) = 20
        System.assertEquals(20, OperationsRequestService.calculatePriorityScore(req));
    }

    @isTest
    static void testScoreBlankFieldsDefaultToMedium() {
        Operations_Request__c req = new Operations_Request__c();
        // Medium 20 + Medium 20 + 0 = 40
        System.assertEquals(40, OperationsRequestService.calculatePriorityScore(req));
    }

    @isTest
    static void testScoreOverdueAddsThirty() {
        Operations_Request__c req = new Operations_Request__c(
            Priority__c = 'High',
            Business_Value__c = 'High',
            Due_Date__c = Date.today().addDays(-5)
        );
        // 30 + 30 + 30 (overdue) = 90
        System.assertEquals(90, OperationsRequestService.calculatePriorityScore(req));
    }

    @isTest
    static void testScoreDueInThirtyDaysAddsTen() {
        Operations_Request__c req = new Operations_Request__c(
            Priority__c = 'Medium',
            Business_Value__c = 'Medium',
            Due_Date__c = Date.today().addDays(20)
        );
        // 20 + 20 + 10 (due within 30 days) = 50
        System.assertEquals(50, OperationsRequestService.calculatePriorityScore(req));
    }

    // Status transitions.

    @isTest
    static void testValidTransitions() {
        System.assertEquals(true, OperationsRequestService.isValidTransition('New', 'Triaged'));
        System.assertEquals(true, OperationsRequestService.isValidTransition('In Review', 'Deployed'));
        System.assertEquals(true, OperationsRequestService.isValidTransition('Rejected', 'New'));
        System.assertEquals(true, OperationsRequestService.isValidTransition('Deployed', 'Closed'));
        System.assertEquals(true, OperationsRequestService.isValidTransition('In Review', 'In Development'));
    }

    @isTest
    static void testInvalidTransitions() {
        System.assertEquals(false, OperationsRequestService.isValidTransition('New', 'Deployed'));
        System.assertEquals(false, OperationsRequestService.isValidTransition('Closed', 'New'));
        System.assertEquals(false, OperationsRequestService.isValidTransition('Triaged', 'Deployed'));
        System.assertEquals(false, OperationsRequestService.isValidTransition(null, 'Triaged'));
        System.assertEquals(false, OperationsRequestService.isValidTransition('New', null));
    }

    @isTest
    static void testValidateTransitionThrows() {
        try {
            OperationsRequestService.validateTransition('New', 'Deployed');
            System.assert(false, 'Expected a StatusTransitionException.');
        } catch (OperationsRequestService.StatusTransitionException e) {
            System.assert(
                e.getMessage().contains('Cannot move'),
                'The error should name the blocked move: ' + e.getMessage()
            );
        }
    }

    // Team rollup.

    @isTest
    static void testCountOpenRequestsByTeam() {
        Team__c teamA = new Team__c(Name = 'Depot Ops', Department__c = 'Operations');
        Team__c teamB = new Team__c(Name = 'Platform Eng', Department__c = 'Engineering');
        insert new List<Team__c>{ teamA, teamB };

        List<Operations_Request__c> requests = new List<Operations_Request__c>{
            new Operations_Request__c(Name = 'A1', Owning_Team__c = teamA.Id, Status__c = 'New'),
            new Operations_Request__c(Name = 'A2', Owning_Team__c = teamA.Id, Status__c = 'Triaged'),
            new Operations_Request__c(Name = 'A3', Owning_Team__c = teamA.Id, Status__c = 'In Development'),
            new Operations_Request__c(Name = 'A4', Owning_Team__c = teamA.Id, Status__c = 'Closed'),
            new Operations_Request__c(Name = 'B1', Owning_Team__c = teamB.Id, Status__c = 'New'),
            new Operations_Request__c(Name = 'NoTeam', Status__c = 'New')
        };
        Map<Id, Integer> counts = OperationsRequestService.countOpenRequestsByTeam(requests);
        System.assertEquals(3, counts.get(teamA.Id), 'Team A has 3 open requests; the closed one does not count.');
        System.assertEquals(1, counts.get(teamB.Id), 'Team B has 1 open request.');
        System.assertEquals(2, counts.size(), 'Only the two teams appear; the teamless request is ignored.');
    }
}
