# QA Plan: <change>

- Status: <Draft (pending approval) | Approved YYYY-MM-DD | Executed YYYY-MM-DD → see [QA-REPORT.md](QA-REPORT.md)>
- Mode: <from-spec | verify>
- Source: <spec path, plan, issue or PR> (<requirement IDs>)
- Basis: <branch @ commit> (<before | after> implementation)
- Amendments: <YYYY-MM-DD: what changed, approved by user> <!-- omit until there is one -->

## Scope

In: <requirement IDs and behaviors>. Out: <exclusions and why>.
Assumptions: <F-n → assumption, confirmed or pending>. Open questions: <Q-n (options; recommendation) → affected cases (Blocked until the user chooses), or none>. Dependencies: <dependency → impact>.

## Risks

<!-- Define what High/Medium/Low mean for this change when it is not obvious. -->

| ID | Failure mode and impact | Likelihood | Priority | Rationale | Coverage |
|---|---|---|---|---|---|
| R-1 | <what fails → who or what is affected> | <High/Med/Low> | <High/Med/Low> | <why> | <TC IDs, or "Excluded: reason (accepted by user)"> |

## Strategy

- Approach: <requirements-based / risk-based / regression / exploratory / mix> (<why it fits>)
- Levels and types: <unit, integration, e2e, manual, non-functional>
- Existing vs new tests: <suites reused; tests to implement>
- Environment and data: <environment, fixtures, mocks, isolation>
- Limitations and trade-offs: <what is not covered and why>

## Scenarios

| ID | File | Covers | Priority |
|---|---|---|---|
| TS-001 | [<name>](scenarios/TS-001-<slug>.md) | <requirement and risk IDs> | <High/Med/Low> |

## Tests to write during implementation

<!-- from-spec mode only: the "automated (to implement)" cases, grouped by level and location. -->

- [ ] <TC IDs> as <unit/integration/e2e> tests in <location or "next to the existing tests for X">

## Execution order

<!-- Standard tier only; detailed tier moves this to EXECUTION-PLAN.md. Reference cases, do not copy their steps. -->

1. <TS/TC IDs> (<level, mode>; <prerequisite>) → <verified command, or how it will be confirmed>
2. <...>

Stop rules: <what blocks later steps>. Retest: <failed case + scenarios the fix can affect>.

## Entry and exit criteria

- Entry: <build available, environment ready, data seeded, ...>
- Exit: <e.g. all High cases Passed with evidence; no open High defects; exclusions recorded>
