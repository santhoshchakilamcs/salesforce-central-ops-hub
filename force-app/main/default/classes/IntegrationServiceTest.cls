/**
 * Tests for IntegrationService. Health is judged from the last sync, so
 * every test pins "now" to a fixed DateTime and moves the sync around it.
 */
@isTest
private class IntegrationServiceTest {

    private static final DateTime NOW = DateTime.newInstance(2026, 12, 2, 12, 0, 0);

    private static Integration__c buildIntegration(String name, String status, DateTime lastSync) {
        return new Integration__c(
            Name = name,
            Status__c = status,
            Integration_Type__c = 'REST API',
            Last_Sync__c = lastSync
        );
    }

    @isTest
    static void testDaysSinceLastSync() {
        Integration__c integ = buildIntegration('Fleet Feed', 'Live', NOW.addDays(-3));
        System.assertEquals(3, IntegrationService.daysSinceLastSync(integ, NOW));
    }

    @isTest
    static void testDaysSinceLastSyncNullWhenNeverSynced() {
        Integration__c integ = buildIntegration('New Feed', 'Live', null);
        System.assertEquals(null, IntegrationService.daysSinceLastSync(integ, NOW));
    }

    @isTest
    static void testHealthHealthy() {
        Integration__c integ = buildIntegration('Fleet Feed', 'Live', NOW.addHours(-1));
        System.assertEquals('Healthy', IntegrationService.healthStatus(integ, NOW));
    }

    @isTest
    static void testHealthStale() {
        Integration__c integ = buildIntegration('Vendor API', 'Live', NOW.addDays(-4));
        System.assertEquals('Stale', IntegrationService.healthStatus(integ, NOW));
    }

    @isTest
    static void testHealthOutdated() {
        Integration__c integ = buildIntegration('Old ETL', 'Live', NOW.addDays(-10));
        System.assertEquals('Outdated', IntegrationService.healthStatus(integ, NOW));
    }

    @isTest
    static void testHealthNeverSynced() {
        Integration__c integ = buildIntegration('New Feed', 'Live', null);
        System.assertEquals('Never Synced', IntegrationService.healthStatus(integ, NOW));
    }

    @isTest
    static void testHealthNotLive() {
        Integration__c integ = buildIntegration('Retired Feed', 'Deprecated', NOW.addHours(-1));
        System.assertEquals('Not Live', IntegrationService.healthStatus(integ, NOW));
    }

    @isTest
    static void testIntegrationsNeedingAttention() {
        List<Integration__c> all = new List<Integration__c>{
            buildIntegration('Healthy Feed', 'Live', NOW.addHours(-1)),
            buildIntegration('Stale Feed', 'Live', NOW.addDays(-4)),
            buildIntegration('Outdated Feed', 'Live', NOW.addDays(-10)),
            buildIntegration('Unsynced Feed', 'Live', null),
            buildIntegration('Planned Feed', 'Planned', null)
        };
        List<Integration__c> attention =
            IntegrationService.integrationsNeedingAttention(all, NOW);
        System.assertEquals(3, attention.size(), 'Stale, outdated, and never-synced need attention; healthy and planned do not.');
        Set<String> names = new Set<String>();
        for (Integration__c integ : attention) {
            names.add(integ.Name);
        }
        System.assert(names.contains('Stale Feed'), 'Stale feed is flagged.');
        System.assert(names.contains('Outdated Feed'), 'Outdated feed is flagged.');
        System.assert(names.contains('Unsynced Feed'), 'Never-synced feed is flagged.');
    }
}
