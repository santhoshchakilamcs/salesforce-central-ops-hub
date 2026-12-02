/**
 * Business rules for Operations Request records.
 *
 * Kept free of SOQL and DML on purpose: every method here is pure logic
 * over the records handed to it, so the rules can be unit-tested without
 * touching the database and reused from triggers, controllers, and flows.
 */
public with sharing class OperationsRequestService {

    /** Thrown when a status change is not an allowed transition. */
    public class StatusTransitionException extends Exception {}

    /**
     * Statuses a request may move to from each status. Anything not listed
     * is rejected by the trigger. Closed is terminal; Rejected can be
     * reopened back to New.
     */
    private static final Map<String, Set<String>> ALLOWED_TRANSITIONS =
        new Map<String, Set<String>>{
            'New' => new Set<String>{ 'Triaged', 'Rejected' },
            'Triaged' => new Set<String>{ 'In Design', 'Rejected' },
            'In Design' => new Set<String>{ 'In Development', 'Rejected' },
            'In Development' => new Set<String>{ 'In Review', 'Rejected' },
            'In Review' => new Set<String>{ 'Deployed', 'In Development' },
            'Deployed' => new Set<String>{ 'Closed' },
            'Closed' => new Set<String>(),
            'Rejected' => new Set<String>{ 'New' }
        };

    /** Statuses that count as finished for queue and rollup purposes. */
    public static final Set<String> CLOSED_STATUSES =
        new Set<String>{ 'Closed', 'Rejected' };

    /**
     * Route a request to a department from its type. Feature work goes to
     * Product, defects and integrations to Engineering, data questions to
     * Data, and everything else to Operations. Unknown or blank types fall
     * back to Operations so nothing is ever left unrouted.
     */
    public static String getRoutedDepartment(String requestType) {
        if (requestType == 'Feature Request') {
            return 'Product';
        } else if (requestType == 'Bug / Issue' || requestType == 'Integration') {
            return 'Engineering';
        } else if (requestType == 'Data Request') {
            return 'Data';
        }
        return 'Operations';
    }

    /**
     * Score a request from 0 to 100 so the queue can sort by urgency.
     * Priority contributes up to 40, business value up to 30, and due-date
     * urgency up to 30 (overdue counts most, then due within 7 days, then
     * within 30 days). Blank priority or business value count as Medium.
     */
    public static Integer calculatePriorityScore(Operations_Request__c req) {
        Integer score = 0;

        String priority = String.isBlank(req.Priority__c) ? 'Medium' : req.Priority__c;
        if (priority == 'Critical') {
            score += 40;
        } else if (priority == 'High') {
            score += 30;
        } else if (priority == 'Medium') {
            score += 20;
        } else {
            score += 10;
        }

        String value = String.isBlank(req.Business_Value__c) ? 'Medium' : req.Business_Value__c;
        if (value == 'High') {
            score += 30;
        } else if (value == 'Medium') {
            score += 20;
        } else {
            score += 10;
        }

        if (req.Due_Date__c != null) {
            Integer daysUntilDue = Date.today().daysBetween(req.Due_Date__c);
            if (daysUntilDue < 0) {
                score += 30;
            } else if (daysUntilDue <= 7) {
                score += 20;
            } else if (daysUntilDue <= 30) {
                score += 10;
            }
        }
        return score;
    }

    /** True when moving from one status to another is an allowed transition. */
    public static Boolean isValidTransition(String fromStatus, String toStatus) {
        if (String.isBlank(fromStatus) || String.isBlank(toStatus)) {
            return false;
        }
        Set<String> allowed = ALLOWED_TRANSITIONS.get(fromStatus);
        return allowed != null && allowed.contains(toStatus);
    }

    /** Throw a readable error unless the transition is allowed. */
    public static void validateTransition(String fromStatus, String toStatus) {
        if (!isValidTransition(fromStatus, toStatus)) {
            throw new StatusTransitionException(
                'Cannot move an Operations Request from ' + fromStatus +
                ' to ' + toStatus + '.'
            );
        }
    }

    /**
     * Count open (not Closed, not Rejected) requests per owning team from an
     * in-memory list. Requests with no owning team are ignored.
     */
    public static Map<Id, Integer> countOpenRequestsByTeam(
        List<Operations_Request__c> requests
    ) {
        Map<Id, Integer> counts = new Map<Id, Integer>();
        for (Operations_Request__c req : requests) {
            if (req.Owning_Team__c == null) {
                continue;
            }
            if (CLOSED_STATUSES.contains(req.Status__c)) {
                continue;
            }
            Integer current = counts.get(req.Owning_Team__c);
            counts.put(req.Owning_Team__c, current == null ? 1 : current + 1);
        }
        return counts;
    }
}
