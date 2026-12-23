# TS-NNN: <scenario name>

- Objective: <behavior verified or risk addressed>
- Covers: <requirement and risk IDs>
- Shared setup: <environment, seeded data, mocks, fake clock, ...>
- Cleanup: <what to reset afterwards, as approved in Data and environment; a step that is not there is a proposal, in chat> <!-- omit if none -->

<!-- Design only: results go to QA-REPORT.md. Use the table by default. -->

<!-- Priority: the rating of the highest approved risk the case covers, else Low. -->

| TC | Source | Priority | Mode | Steps | Expected | Evidence |
|---|---|---|---|---|---|---|
| TC-NNN | <spec §AC-n, F-n, issue, file:line, or regression> | <High/Med/Low> | <automated (to implement / existing) / manual> | <ordered actions> | <observable result, state change, and what must not happen> | <test output, query, log, screenshot> |

<!-- When a case needs more than a table row (complex setup, many steps, state transitions), use a block instead: -->

## TC-NNN: <specific behavior>

- **Source:** <spec section, F-n, issue, file:line, or regression>
- **Priority / Mode:** <High/Med/Low> · <automated (to implement / existing) / manual>
- **Preconditions and data:** <state required; concrete, safe fixture values>
- **Steps:** <ordered actions; exact commands only if verified>
- **Expected:** <observable, measurable behavior; state transitions; negative side effects that must not occur>
- **Evidence:** <what proves the expected result>
- **Cleanup:** <if needed>

<!-- Exploratory work: replace the steps with a charter. -->

## TC-NNN (exploratory): <area>

- **Charter:** explore <area> with <resources> to discover <information or risk>
- **Boundaries:** <in and out of bounds> · **Timebox:** <if agreed>
- **Record:** <observations, questions and defects to capture>
