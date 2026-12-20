# Mode: from spec (before implementation)

Goal: a QA plan the implementer can build tests from. Nothing is executed in this mode beyond the preliminary checks SKILL.md allows.

1. **Extract requirements** from the source. Reuse its IDs, else assign REQ-n. Capture expected behavior including happy paths, boundaries, error handling, state transitions, non-functional needs and explicit exclusions.
2. **Record spec findings** (F-n): ambiguous, untestable, contradictory or missing behavior. Propose a concrete assumption for each. Before code exists, these are often the most valuable output.
3. **Read the codebase only for test context**: test frameworks, existing suites, fixtures, conventions, and code the change will touch (regression candidates). Do not design cases against code that does not exist yet.
4. **Send the proposal** (format in SKILL.md) and stop for approval.
5. **Write the plan** for the approved tier from the templates. For each case answer: what can go wrong, how it is verified, and what observable evidence proves it. Cover acceptance criteria, material negative, boundary and failure cases, and regression of touched behavior; skip redundant cases. Set the execution mode: `automated (to implement)`, `automated (existing)`, `manual` or `exploratory`.
6. **Plan the execution order without inventing commands.** Name the framework or suite to use and how commands will be confirmed after implementation.
7. **Fill "Tests to write during implementation"** in the QA plan: the to-implement cases grouped by test level and location, so they can be built alongside the code.
8. Set the plan status to `Approved <date>`, run the handover check in SKILL.md, and tell the user that invoking `/qa` after implementation resumes this folder to verify it.
