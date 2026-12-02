# Central Ops Hub

A Salesforce DX project that gives cross-functional teams one central
place to ask for work, see where it stands, and find the systems it
touches. Built as a personal project; it is not deployed to any live
org and is not used by any real company.

## What it does

- **Operations Request** (`Operations_Request__c`) — a request for work
  on the hub: a feature, a fix, an integration, a process change, or a
  data question. Requests move through a status workflow (New → Triaged
  → In Design → In Development → In Review → Deployed → Closed) and
  only the transitions in `OperationsRequestService` are allowed.
- **Automatic routing and scoring** — a trigger routes each new request
  to a department from its type and computes a 0–100 priority score
  from priority, business value, and due-date urgency, so the queue is
  already sorted when a triager opens it.
- **Team** (`Team__c`) and **Integration** (`Integration__c`) — the
  teams that own work and the outside systems the hub connects to.
  `IntegrationService` labels each integration Healthy, Stale,
  Outdated, Never Synced, or Not Live from how long ago data last
  flowed, and lists the ones that need attention.
- **Request queue** — the `opsRequestQueue` Lightning Web Component
  shows open requests most urgent first, with a status filter and a
  count of work by status. Add it to a Home or App page in App Builder.
- **Guardrails** — a new request cannot have a past due date, effort
  estimates cannot be negative, and a request cannot close without
  resolution notes.

## Project structure

```text
sfdx-project.json
config/project-scratch-def.json
force-app/main/default/
  applications/Central_Ops_Hub.app-meta.xml
  classes/
    OperationsRequestService.cls          # routing, scoring, transitions, rollups
    OperationsRequestTriggerHandler.cls   # before-insert / before-update logic
    IntegrationService.cls                # integration health checks
    OpsRequestQueueController.cls         # Apex for the queue component
    *Test.cls                             # test classes (see Tests)
  lwc/opsRequestQueue/                    # request queue component
  objects/
    Operations_Request__c/                # fields, validation rules, list views
    Team__c/
    Integration__c/
  tabs/                                   # tabs for the three objects
  triggers/OperationsRequestTrigger.trigger
docs/design.md                            # user research, design, change management
```

## Deploy to a free Developer Edition org

You need the Salesforce CLI (`sf`). Get a free org at
https://developer.salesforce.com/signup (no credit card; a Developer
Edition org is free).

```bash
# 1. Log in to the org from the CLI (opens a browser window).
sf org login web --alias centralops

# 2. Deploy everything in this project.
sf project deploy start --target-org centralops

# 3. Open the org and find the "Central Ops Hub" app in the App Launcher.
sf org open --target-org centralops
```

### Or use a scratch org (needs a Dev Hub)

```bash
sf org create scratch --definition-file config/project-scratch-def.json \
  --alias centralops-scratch --set-default --duration-days 7
sf project deploy start
sf org open
```

## Run the tests

There are 31 test methods across 4 test classes
(`OperationsRequestServiceTest`, `OperationsRequestTriggerHandlerTest`,
`IntegrationServiceTest`, `OpsRequestQueueControllerTest`). They cover
routing, the priority score, every allowed and blocked status
transition, the validation rules, integration health, and the queue
controller's queries. Run them after deploying:

```bash
sf apex test run --target-org centralops --code-coverage --result-format human
```

Note: the tests have not been executed in this environment — no
Salesforce org was available here, and no org was created or signed
into. Run the command above after deploying to confirm they pass.

## Try it out

1. Create a few Team records (Operations, Product, Engineering, Data).
2. Create an Operations Request with a type and a due date, and watch
   the routed department and priority score fill in.
3. Move it through the workflow. Try skipping a step (New straight to
   Deployed) — the trigger blocks it.
4. Add the `opsRequestQueue` component to the Home page in App Builder
   to see the queue.
5. Create an Integration, set it Live with a last sync a few days ago,
   and check its health in `IntegrationService`.
