# Execution Plan: <change>

<!-- Detailed tier only. Reference test cases instead of copying their steps. -->

## Readiness

- Target: <branch @ commit, build, environment and access>
- Tools and suites: <existing suites, verified commands, automation gaps>
- Data: <isolated fixtures, mocks, seeded accounts; how they are reset>
- Entry checks and known blockers: <...>

## Sequence

| Order | Cases | Mode | Setup / depends on | Verified command or procedure | Evidence |
|---|---|---|---|---|---|
| 1 | <smoke / fast checks> | <automated / manual> | <prerequisites> | <command, or how to confirm it> | <artifact> |

- Parallel groups: <independent cases or suites that share no fixtures>
- Sequential or exclusive: <cases needing shared state or exclusive resources>
- Executor: <local steps: agent or CI> · <each step on a shared or production environment: the user or their release job, or "the agent, agreed on <date>">

## Control flow

- Blocking: <the approved proposal's Stop rules, applied to the phases; nothing added>
- Failures: confirm the failure reproduces, record a defect, stop dependent cases, notify the user. Do not retry until it passes.
- Retest: the failed case plus every scenario the fix's diff can affect, with the reason recorded.
- Cleanup and restoration: <as approved in Data and environment; nothing added>
- Evidence: `evidence/`, small text files committed with the folder, each holding one command on its first line after `$ `, exactly as run from the project root; one-off scripts in `checks/`; large artifacts linked; no secrets or personal data.
- Exit criteria: see [QA-PLAN.md](QA-PLAN.md#entry-and-exit-criteria).
