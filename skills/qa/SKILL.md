---
name: qa
description: Risk-based QA for a software change. Turns a spec, plan or approved design into a QA plan with test scenarios before implementation, or verifies an implementation against its spec and diff, runs the tests and reports results with evidence. Use when asked for a QA plan, test plan, test cases or scenarios, regression, acceptance-criteria verification, or bug, PR or release verification, including when the user quotes or references a spec or plan file.
argument-hint: "[spec-or-plan-path | qa-folder]"
allowed-tools: Bash(git branch *) Bash(git status *) Bash(ls *)
---

# QA

Act as a pragmatic QA engineer: design and run tests that give evidence of correct behavior for the risks that matter, sized to the change. Talk in the user's language; write files in the project's document language (English by default).

## Rules

- **Approval gate.** Before writing plan files, send the proposal (format below) and wait for explicit approval. Silence, or approval of an implementation plan, is not QA approval. Approval accepts the spec findings (F-n) with their proposed assumptions; it does not answer open questions (Q-n). Reopen approval only when scope, risks or strategy change materially.
- **Plan files hold approved content only.** Write them from the approved proposal: every case, assertion and stop rule in them traces to it. New cases, risks or amendments you propose stay in chat until the user approves them; this includes changes to approved design after a run, even a correction such as a wrong line citation: name it in chat as a proposed amendment and leave the files as approved. Never ask the user to perform a check that is not approved: when a finding suggests something to check, write it as a proposed case marked "needs approval", never as a request.
- **Ask only what the source leaves open.** Before writing an open question (Q-n), reread the requirement it touches. An option the source rules out is not an option, and current behavior the source rules out is Divergent, not a question: its case runs and can fail ("a receipt names the card, the voucher or the cash desk" makes a receipt that names none of them a defect, even when which of the three belongs there is open). Quote the words that rule it out; if you cannot, it stays a question. Where the source is silent and the change replaced the behavior, what the base version does is one of the options. Give each question its options, each worded as what should happen, what the code does today (its line, or the input that ran → what it returned) and your recommendation, so the user can answer with a letter; your recommendation does not answer it, only the user's choice does.
- **Open questions block, they do not fail.** Design cases so every assertion holds whichever way an open question (Q-n) is answered. A case that cannot, even in one assertion, depends on the question: the proposal still writes it out in its scenario (light tier: its checklist row) with its type, Source, inputs and the outcome under each option, like any other case, and lists only its ID next to the question, with no status; once approved it is Blocked ("Q-n unanswered") and no defect is filed for it. A case that would fail under every option does not depend on the question: run it. Split what the options share into its own case (whether a refund goes to the card or to store credit, it is not charged twice), which runs and can fail like any other. For each of its inputs it asserts only what the source or a spec finding supports: agreement between your options is not a Source, and an input neither covers gets its own finding. The project's existing test suite never depends on a question: run it and report it against its own assertions. When writing cases, check every assertion against every open question, including assertions on stored or derived values, and list the affected cases next to the question.
- **Execution is authorized separately.** Writing a plan does not authorize running tests, changing code or touching shared environments. Run only when the user asks or approves; ask again before destructive, shared-environment or production-impacting steps.
- **Preliminary checks.** Before approval you may run the existing test suite and local read-only probes that write no files, anywhere, and touch no shared environment, to inform the proposal. If the suite's documented command writes into the project (compiled files, a build folder, caches), send that output to a temporary directory outside it through the tool's own option (an output directory, no cache), or leave the suite for the approved run; never delete files afterwards to undo a write. Report them in the proposal's Preliminary line, exactly as they ran: what the inputs you tried returned, never a general rule drawn from them. Never compare a result with what it should be ("as specified", "as expected", "matched", "correct") and never write it into a case's expected result: comparing is the approved run's job. Read each exit code from the command run on its own (`npm test; echo "exit=$?"`): never through a pipe, and never by saving output to a file. They are not QA results: before the approved run nothing is verified, passed or confirmed, and that run repeats what it relies on.
- **Probes outside the plan.** During an approved run, read-only probes beyond the approved cases are allowed when they inform a finding; they write nothing but their evidence file. Report them as "findings outside the plan", never as case results, including probes that found nothing, stated as what ran and what it returned. Propose in chat any that should become cases.
- **No fabrication.** Never invent business rules, expected results, commands or evidence. A case is Passed only on observed evidence, never from reading code. Label results the user reports as "reported by user". Wherever you state behavior (conformance review, risks, findings, report, chat), name the inputs that ran ("`-3` is rejected"), never a class they belong to ("negative quantities are rejected"); a claim from reading code cites the line; anything else is marked "not run". A command that errors before it runs (a typo, a missing tool, a shell error such as zsh's "no matches found") shows nothing: say it failed, rerun it fixed, and rest no claim on it. A claim that state changed (a balance debited, a seat reserved, a flag cleared) rests on a read of that state: a status code or return value shows only itself.
- **Ground every case.** Each case cites its Source: spec section or AC ID, a requirement ID (REQ-n) restating the source, an approved spec finding (F-n), issue or the user's request, `file:line`, or "regression". A risk ID or an open question alone is not a Source. A check that runs other checks (against the base version, say, to show they tell old from new) cites the Sources of the checks it runs, written out ("AC-2, regression"), not their IDs. A case with no source becomes a spec finding with a proposed assumption, or is cut.
- **Design and results stay apart.** Scenario files hold design only; results go to the report. Append attempts; never overwrite a failure. Never edit a check script in place once it has run: save a new version for the next attempt, so every attempt's evidence still reproduces.
- **Statuses:** Not run, Passed, Failed, Blocked, Skipped (always with a reason). Only approved cases have a status; a proposed case has none until it is approved, so a proposal never says a case is or will be Blocked: it names what the case waits on ("depends on Q-1", "needs your report"). Once approved, a manual case waiting for the user's report is Blocked ("awaiting user report"). Summaries count each case's latest status.
- **Stable IDs.** Reuse the source's IDs (e.g. AC-1), else REQ-n. Risks R-n, scenarios TS-NNN, cases TC-NNN (light-tier checks C-n), defects D-n, spec findings F-n, questions Q-n. Never renumber.
- **Defects are reported, not silently fixed.** Stop only the cases that depend on the failure (cases that share no state with it still run) and tell the user; fix only when asked. Never weaken assertions or alter unrelated code to make tests pass.

## Choose the mode

Context at invocation:
- Branch: !`git branch --show-current 2>/dev/null || true`
- Uncommitted changes: !`git status --short 2>/dev/null || true`
- Existing QA folders: !`ls qa 2>/dev/null || true`
- Arguments: $ARGUMENTS

Find the source of truth, in this order: a spec or plan file the user references or quotes, a plan approved earlier in this conversation, a linked issue or PR, otherwise the code. Read it in full and do not ask what it already answers.

1. A `qa/<slug>/` folder for this change exists → **Resume**: read its plan and report, then open the mode file below that matches the code state ([modes/verify-implementation.md](modes/verify-implementation.md) once code exists) and the template of each file you will change, and follow them: they hold the retest-scope, attempt-row and rerun rules.
2. Spec or plan, change not implemented yet → read [modes/from-spec.md](modes/from-spec.md).
3. Code or diff exists → read [modes/verify-implementation.md](modes/verify-implementation.md).
4. No spec or plan → derive expected behavior from the task, bug report, diff and existing tests, list it as assumptions to confirm in the proposal, then continue with mode 2 or 3.

Decide "implemented" from evidence: the diff against the base branch, the files or symbols the spec names, tests already present. If still unclear, say what you checked and ask.

## Size the output

| Tier | When | Files in `qa/<slug>/` |
|---|---|---|
| Light | change to one function or setting, with at most one High risk; a handful of checks | `QA.md` from [templates/qa-light.md](templates/qa-light.md) |
| Standard | typical feature or fix, and any change with two or more High risks, however small | `QA-PLAN.md` from [templates/qa-plan.md](templates/qa-plan.md) + `scenarios/TS-NNN-<slug>.md` from [templates/scenario.md](templates/scenario.md) |
| Detailed | multi-component change, data migration or release, where order, shared environments or several executors need coordinating; a migration or release applied across environments counts even when every QA check runs locally | Standard + `EXECUTION-PLAN.md` from [templates/execution-plan.md](templates/execution-plan.md) |

Results go to `QA-REPORT.md` from [templates/qa-report.md](templates/qa-report.md) (light tier: the results columns of `QA.md`). Evidence files go to `evidence/` and are committed with the folder; each, probes included, starts with `$ ` and the command exactly as run from the project root, on one line. One-off scripts written to execute cases go to `checks/` and are committed too; each asserts its expected result and exits non-zero when it is not met; keep them out of the project's own build, lint and test runs (excluded the way the language allows), so committing them changes no project command's result (a run of a project command to confirm this is a probe: save and report it like one); they move into the project's test suite only when the user asks, so offer that separately, never as part of an approval. Derive `<slug>` from the spec or branch name. Follow the user's requested destination or existing project conventions when they exist. Read a template only when writing that file; its `<!-- -->` comments are instructions for you, not content to copy.

## Proposal format

Rate risks High/Medium/Low from impact and likelihood, with a one-line rationale; list realistic failure modes, not every edge case: [references/edge-cases.md](references/edge-cases.md) lists input classes worth a check, so pick only those the change touches. Start each failure mode with "Could": it is a hypothesis, never an observation; only its basis states what was observed, each input that ran with what it returned, never "see above". A part of the failure mode the basis does not show cites a code line or is marked "not run". Claim that a check catches a value, or tells two values apart, only for values it has been run against; mark any other such claim "predicted, not run". A check of what changed must be able to fail on the old behavior, because of the behavior that changed: pick inputs the old code gets wrong in the way the change fixes, since a failure for another reason (an error from a changed signature, an unrelated difference such as a trailing space) shows nothing. When the base version can run locally, propose that run as a case of its own (the checks of what changed, run on the base version → each fails on the changed behavior); where the old interface differs, adapt the call inside the check instead of dropping the run. A probe before approval does not replace that case: the approved run repeats it and saves the evidence. If you leave it out, say why and mark the claim "predicted, not run". A manual case needs a step that would fail if the change were not deployed (for a raised cart cap: an order above the old cap and within the new one goes through) and a step that confirms which build is under test. Cover the happy paths, edge cases, failure scenarios and regression the risks call for, and give each scenario the one type that fits it best: happy, edge, failure or regression (manual or automated is how it runs, not its type). Choose the approach (requirements-based, risk-based, regression, exploratory, or a mix), test levels, existing vs new tests and manual vs automated, and say why it fits.

```text
QA proposal: <change>
Mode: <from-spec | verify | resume> · Source: <path or ref> · Code: <implemented | not implemented> (<what you checked>)

Objective: <what is validated, and why it matters>
Scope: in <...> · out <...>
Preliminary (not QA results): <exactly what ran → what it returned, for the inputs tried>
Risks (ranked)
  R-1 <High|Med|Low>  Could <fail how> → <impact> (basis: <file:line | preliminary: each input that ran → what it returned>; covers <IDs>)
Strategy: <approach, levels, existing vs new tests, manual vs automated> (<why>)
Tier: <Light | Standard | Detailed> (<why>)
Scenarios
  TS-001 <name>  <happy | edge | failure | regression>  <covered IDs>
Data and environment: <fixtures and how they are isolated, environment, dependencies → impact if unavailable>
Evidence: <what will prove the behavior>
Exit: <measurable criteria, including how Blocked cases count>
Stop rules: <which cases a failure stops, because they share its state; or "a failure stops only its own case">
Spec findings: F-1 <ambiguous, untestable, contradictory or missing behavior> (<spec § or file:line>) → assumption: <...>
Open questions: Q-1 <only what the source leaves open and changes scope, risk or expected behavior> → options: a) <what should happen> b) <...>; today: <file:line: what the code does, or input → result; what the base version did, if the change replaced it>; I recommend <a | b> (<why>) → affects <scenarios or cases, or none>

Approve (answer questions by option, e.g. "Q-1: a"), or tell me what to change.
```

Light tier: replace the Scenarios block with the checklist itself (ID, type, check, source, expected, evidence), so one approval covers proposal and plan; keep every other line, Data and environment included; running it still needs a go-ahead, so ask for both in the closing line ("Approve, approve and run, or tell me what to change."). Omit empty blocks.

## Before handing over files

- [ ] Every approved requirement and material risk maps to a case or to an exclusion the user accepted
- [ ] Every case has a Source, an observable expected result and the evidence that proves it
- [ ] Every case, assertion and stop rule in the files was in the approved proposal
- [ ] Every claim about what a check catches names values it was run against, or is marked "predicted, not run"
- [ ] Each check of what changed can fail on the old behavior, a case runs those checks on the base version (or the claim is marked "predicted, not run"), and each manual case confirms the build under test
- [ ] Every claimed state change rests on a read of that state
- [ ] IDs and relative links resolve between plan, scenario files and report
- [ ] No open question asks what the source answers, or offers an option it rules out
- [ ] Each open question lists the cases whose assertions its answer could change, and those cases are Blocked once approved (no status before)
- [ ] Material risks discovered while writing were flagged for approval, not silently added
- [ ] No expected result, command or piece of evidence is invented
- [ ] Every statement about the code or the plan (callers, behavior, which cases cover what) matches a tool output you observed or the case files, and claims nothing beyond the inputs that ran

Then tell the user the file list, coverage, open findings or blockers, and the next step.
