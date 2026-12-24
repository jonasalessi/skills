# QA Report: <change>

- Plan: [QA-PLAN.md](QA-PLAN.md) · approved YYYY-MM-DD · amended <YYYY-MM-DD (what)>
- Executed: YYYY-MM-DD · <agent (automated) · user (manual)>
- Environment: <environment, test data, mocks>
- Builds: <run 1 = branch @ commit · run 2 = @ commit (reason)>
- Commands: <exact commands as run, re-runnable without edits; one-off scripts under checks/>

## Summary (latest status per case)

| Status | Count | Cases |
|---|---|---|
| Passed | <n> | <IDs> |
| Failed (open) | <n> | <IDs> |
| Blocked | <n> | <IDs> |
| Skipped | <n> | <IDs> |
| Not run | <n> | <IDs> |

## Conformance review (spec vs code)

<!-- verify mode: findings, not test results. An item with an open defect is Divergent here, even if the review before the run said Implemented. -->

| Item | Result | Location | Follow-up |
|---|---|---|---|
| <AC-n or Extra> | <Implemented / Divergent / Missing / Extra> | <file:line> | <D-n, R-n, Q-n or —> |

## Results by scenario

### TS-NNN <name>: <Passed | Failed | Blocked | Partly run>

| Case | Attempt · build | Status | Actual vs expected | Evidence |
|---|---|---|---|---|
| TC-NNN | 1 · run 1 | <status> | <what was observed against the expected result> | <evidence/<file> + line, or defect D-n> |

<!-- After a fix, add a note on retest scope: what was rerun and why the rest was not. -->

## Defects

| ID | Case | Severity | Inputs → actual vs expected | Steps (evidence command) | Location | Base version | Status |
|---|---|---|---|---|---|---|---|
| D-n | TC-NNN | <High/Med/Low (risk)> | <each input that ran → what it returned, against the expected result; a count for each effect; "rests on F-n" when only that assumption says what to expect> | <`$ <command>` from the evidence file> | <file:line of the statement itself: what it does; when two programs disagree, the line on both sides and which one breaks the source> | <what it returned for these inputs, or "not run" (<why>)> → <regression / older gap / new / unknown, for each input where they differ> | <Open / Fixed in commit · retested> |

## Pending manual cases

<!-- Omit if none. The same steps given in chat, so they outlive it. -->

- <TC-NNN>: <exact steps> → report back <what to send>

## Findings outside the plan

<!-- Read-only probes beyond the approved cases: observations, not case results. List probes that found nothing too. If no probe ran, write "No probes run." instead of omitting the section. -->

| Finding | Probe and evidence | Proposed case (needs approval) |
|---|---|---|
| <what was observed> | <evidence/<file>> | <new case or —> |

## Exit criteria

| Criterion | Status | Evidence |
|---|---|---|
| <criterion from the plan> | <Met / Not met / Unknown> | <case IDs or artifact> |

## Residual risk and recommendation

- <what did not run (untested, blocked or excluded) → impact if it fails; a risk, not a result>

**<Ready | Not ready | Conditional>:** <rationale and conditions, citing case and defect IDs rather than restating behavior>. Limits: <each case, manual ones included, whose steps also pass on the base version or never reach the change: its pass does not show that the change works or is deployed; or "none">. The release decision is the user's.
