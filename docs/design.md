# Central Ops Hub — design

A Salesforce app that gives cross-functional teams one place to ask for
work, see where it stands, and find the systems it touches. It is a
personal project, built locally and not deployed to any live org.

## 1. User research

The hub serves four groups. No user interviews were run for this project;
the groups and needs below are the working model the design is built
around, drawn from how a central operations tool is actually used.

| Group | What they need from the hub |
|---|---|
| Requesters (any team) | One place to ask for work, in plain language, and a way to see what happened to the request without chasing someone in chat. |
| Triagers (hub owners) | A queue that is already sorted by urgency, with the routing decided, so triage is a review, not a research task. |
| Owning teams (Operations, Product, Engineering, Fleet, Data) | Requests that arrive with the context attached: what is wanted, why it matters, when it is needed, and which outside system it touches. |
| Leadership | A defensible answer to "what are we working on and why": every request carries its business value, its score, and its resolution note. |

What the research says the tool must do:

- Accept a request without requiring the requester to know who owns it.
  Routing is the tool's job, not the requester's.
- Make status visible and honest. A request is either moving through the
  workflow or it is closed with a note saying what happened. Silent
  queues are where requests go to die.
- Keep the context attached to the work. The owning team should not have
  to re-interview the requester to start.
- Let teams find and reuse what already exists. If a similar request was
  answered before, its resolution note is the answer.

## 2. Design

### Object model

- **Operations Request** — the core record. Fields: title, description,
  request type, priority, business value, due date, effort estimate,
  status, owning team, related integration, requester, resolution notes,
  routed department, priority score.
- **Team** — a cross-functional team: department, team lead, Slack
  channel, active flag. Requests link to the team that owns them.
- **Integration** — an outside system the hub connects to: system name,
  integration type (REST API, event/streaming, batch/ETL, manual),
  status, endpoint URL, owner team, last sync.

Relationships: a request optionally belongs to one team and one
integration; a team owns many requests and many integrations.

### Key flows

1. **Submit.** A requester creates an Operations Request with a title,
   a description, a type, and a due date. The trigger fills in the
   rest: status starts at New, priority and business value default to
   Medium, the request is routed to a department from its type
   (feature work to Product, defects and integrations to Engineering,
   data questions to Data, everything else to Operations), and a
   priority score is computed from priority, business value, and
   due-date urgency (0–100).
2. **Triage.** The queue (Lightning Web Component `opsRequestQueue`)
   lists open requests most urgent first, with a status filter and a
   count of work by status. Triage assigns an owning team and an
   effort estimate.
3. **Work.** Status moves New → Triaged → In Design → In Development
   → In Review → Deployed → Closed. Only those transitions are allowed;
   the trigger blocks anything else. Rejected requests can be reopened
   to New. Closed is terminal.
4. **Close.** A request cannot close without resolution notes, so the
   record stays useful for the next team that reads it.

### Guardrails

- Due date cannot be in the past for a new request.
- Effort estimates cannot be negative.
- Resolution notes are required before closing.

### Integration points

Integrations are tracked, not executed, by this app: each Integration
record names the outside system, how data moves, who owns it, and when
data last flowed. `IntegrationService` turns the last sync into a
health label — Healthy (synced within a day), Stale (2–7 days),
Outdated (more than 7 days), Never Synced, or Not Live — and lists the
integrations that need attention. The endpoint URL is documentation
for the owning team; the hub makes no callouts.

### Scoring

Priority score = priority (Critical 40, High 30, Medium 20, Low 10) +
business value (High 30, Medium 20, Low 10) + due-date urgency
(overdue 30, due within 7 days 20, due within 30 days 10). Blank
priority or business value counts as Medium. The maximum is 100.

## 3. Change management

Rolling this out to teams that already work in chat threads and
spreadsheets is the hard part; the code is the easy part.

- **Pilot with one team.** Start with a single owning team and its
  requesters. Fix the routing and the queue against real requests
  before inviting everyone in.
- **Make the hub the easiest path.** A request filed in the hub gets
  routed, scored, and answered in the open. A request filed in chat
  gets none of that. Teams move when the hub is visibly less work
  than the workaround.
- **Feedback sessions, then changes.** Hold a short feedback session
  with each team after its first two weeks. Improvements go back into
  the hub as Process Improvement requests, so the feedback loop is
  the same workflow teams already use.
- **Transition in the open.** When a team moves in, its open work
  moves with it: existing requests are filed in the hub with their
  current status, so nothing is lost in the switch.
- **Standards are set by example.** The hub owner triages in the open,
  writes resolution notes on every close, and keeps the integration
  health list current. Teams copy what they see working.
