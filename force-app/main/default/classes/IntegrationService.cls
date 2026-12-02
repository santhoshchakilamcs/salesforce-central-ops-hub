/**
 * Health checks for Integration records. A connection is only as good as
 * its last successful sync, so health is judged from how long ago data
 * last flowed, not from what the status field claims.
 */
public with sharing class IntegrationService {

    /** Health labels returned by healthStatus. */
    public static final String HEALTHY = 'Healthy';
    public static final String STALE = 'Stale';
    public static final String OUTDATED = 'Outdated';
    public static final String NEVER_SYNCED = 'Never Synced';
    public static final String NOT_LIVE = 'Not Live';

    /**
     * Whole days between the last sync and the given moment, or null when
     * the integration has never synced. A sync timestamp in the future
     * counts as 0 days (clock skew, not a real delay).
     */
    public static Integer daysSinceLastSync(Integration__c integ, DateTime asOf) {
        if (integ.Last_Sync__c == null || asOf == null) {
            return null;
        }
        Integer days = integ.Last_Sync__c.date().daysBetween(asOf.date());
        return days < 0 ? 0 : days;
    }

    /**
     * Health of one integration at a given moment:
     * - Not Live: the integration is not in Live status.
     * - Never Synced: live, but no sync has ever been recorded.
     * - Healthy: synced within the last day.
     * - Stale: synced 2 to 7 days ago.
     * - Outdated: synced more than 7 days ago.
     */
    public static String healthStatus(Integration__c integ, DateTime asOf) {
        if (integ.Status__c != 'Live') {
            return NOT_LIVE;
        }
        if (integ.Last_Sync__c == null) {
            return NEVER_SYNCED;
        }
        Integer days = daysSinceLastSync(integ, asOf);
        if (days <= 1) {
            return HEALTHY;
        } else if (days <= 7) {
            return STALE;
        }
        return OUTDATED;
    }

    /**
     * The integrations in a list that need attention: anything stale,
     * outdated, or never synced. Live and healthy integrations are left out.
     */
    public static List<Integration__c> integrationsNeedingAttention(
        List<Integration__c> integrations,
        DateTime asOf
    ) {
        List<Integration__c> attention = new List<Integration__c>();
        for (Integration__c integ : integrations) {
            String health = healthStatus(integ, asOf);
            if (health == STALE || health == OUTDATED || health == NEVER_SYNCED) {
                attention.add(integ);
            }
        }
        return attention;
    }
}
