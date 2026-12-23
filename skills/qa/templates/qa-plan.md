# QA Plan: <change>

- Status: <Draft (pending approval) | Approved YYYY-MM-DD | Approved YYYY-MM-DD · Executed YYYY-MM-DD → see [QA-REPORT.md](QA-REPORT.md)>
- Mode: <from-spec | verify>
- Source: <spec path, plan, issue or PR> (<requirement IDs>)
- Basis: <branch @ commit> (<before | after> implementation)
- Amendments: <YYYY-MM-DD: what changed, approved by user> <!-- omit until there is one -->

## Objective

<What is validated and why it matters, in one or two sentences.>

## Scope

In: <requirement IDs and behaviors>. Out: <each thing left out, by name (why it gets no case), as approved; nothing here about how the code or the base version behaves>.
Assumptions: <F-n → assumption, confirmed or pending>. Open questions: <Q-n (the AC-n, REQ-n or F-n it comes from): options; today: <file:line, or input → result; what the base version did>; recommendation → affected cases (Blocked until the user chooses), or none>.

## Risks

<!-- Define what High/Medium/Low mean for this change when it is not obvious. -->

| ID | Failure mode and impact | Rating | Rationale | Coverage |
|---|---|---|---|---|
| R-1 | <what fails → who or what is affected> | <High/Med/Low, as approved> | <the approved rationale> | <TC IDs, or "Excluded: reason (accepted by user)"> |

## Strategy

- Tier: <Standard | Detailed> (<why, as approved>)
- Approach: <requirements-based / risk-based / regression / exploratory / mix> (<why it fits>)
- Levels and types: <unit, integration, e2e, manual, non-functional>
- Existing vs new tests: <suites reused; tests to implement>
- Limitations and trade-offs: <what is not covered and why>

## Scenarios

| ID | File | Type | Covers | Priority |
|---|---|---|---|---|
| TS-001 | [<name>](scenarios/TS-001-<slug>.md) | <happy / edge / failure / regression> | <requirement and risk IDs> | <High/Med/Low> |

## Test data and environment

- Data: <fixtures and datasets, how each run is isolated and reset>
- Environment: <where it runs, versions, access needed>
- Dependencies: <service or tool → impact if unavailable, and the cases it blocks>

## Tests to write during implementation

<!-- from-spec mode only: the "automated (to implement)" cases, grouped by level and location. -->

- [ ] <TC IDs> as <unit/integration/e2e> tests in <location or "next to the existing tests for X">

## Execution order

<!-- Standard tier only; detailed tier moves this to EXECUTION-PLAN.md. Reference cases, do not copy their steps. -->

1. <TS/TC IDs> (<level, mode>; <prerequisite>) → <verified command, or how it will be confirmed>
2. <...>

Stop rules: <copied from the approved proposal's Stop rules line>. Retest: <failed case + scenarios the fix can affect>.

## Entry and exit criteria

- Entry: <build available, environment ready, data seeded, ...>
- Exit: <as approved; a Failed case of any requirement leaves it unmet>
