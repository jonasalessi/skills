# Mode: verify implementation (after implementation, or resume)

Goal: evidence that the implementation does what the source of truth says, and a report with a recommendation.

## 1. Gather

- The source of truth and the existing `qa/<slug>/` folder, if any.
- The diff against the base (`git diff <base>...HEAD` plus uncommitted changes) and the files it touches. Take the base from the plan's Basis line, else the repository's default branch. Read each commit hash with a command of its own: `git rev-parse --short <ref>` fails when given two refs.
- Existing tests that cover the touched code, and how the project runs them (package scripts, Makefile, CI config). Record only commands you have verified.

## 2. Conformance review

Before planning, compare each requirement with the diff by reading the code. Each status rests on the code line it cites. Probe results never appear in this review: they go in the proposal's Preliminary line, each input → what it returned.

```text
Conformance review: spec vs diff (preliminary: findings, not test results)
  AC-1  Implemented  <file:line>
  AC-2  Divergent    <file:line>: <what differs from the spec>
  AC-3  Missing      <where it was expected>
  Extra <behavior not in the spec>  <file:line> → new risk R-n
  Cost  <file:line: the loop, scan, query or process start the change adds, and what its work grows with> → new risk R-n (or "none added")
  Stale <doc file:line the diff does not touch: the statement the change makes false> → F-n and its case (or "none; searched <files> for <terms>")
```

Nothing becomes Passed from this review or its preliminary checks. Divergent and Missing items become cases that can fail, and become questions only where the source leaves the expected behavior open; Extra items become new risks.

The Cost and Stale lines are always filled in, because right results and passing tests hide both:

- **Cost:** follow each piece of added work to its callers and ask how often it runs, over how much, and what makes it grow. Work that is repeated for every item of a collection that can grow (rereading an order's history for each of its lines) is a risk even when every result is right. Its case grows what grows together in real use (the lines of one order and the history they read, not the number of orders), runs at two sizes, the second at least four times the first, and compares the work done: count reads or calls where the code allows it, time it otherwise. Expected: the work grows about as much as the input does. Four times the lines for sixteen times the reads fails, however fast both runs were. The Source is the requirement that limits the work, else a spec finding that assumes this growth. Never set a time or size limit the source does not state.
- **Stale:** search the user-facing text the diff does not touch (README, docs, help, setting descriptions) for the behavior the change replaces, by its old wording, names, messages and limits, and read in full each page that describes the feature, limitations included, not only its diff. A statement the change makes false becomes a spec finding whose assumption is that the text must change, and gets a case of its own: read every false statement you found → none of them still says it. That case runs with the others, fails while one of them stands, and its defect is counted like any other.

## 3. Plan

- **No plan yet:** assess risks with the focus on what changed and on the conformance findings, send the proposal, stop for approval, then write the plan from the templates.
- **Plan exists:** propose new or changed risks and cases from the conformance findings as an amendment, in chat. After approval, record it in the plan's Amendments line and update the affected scenario files. Unchanged parts need no re-approval.
- **`automated (to implement)` cases:** point them to the tests that now exist. Tests still missing are a coverage gap to report. To execute those cases, write one-off scripts in `qa/<slug>/checks/`; add tests to the project's suite only when the user asks.

## 4. Execute (only when authorized)

- **Readiness:** write the plan files first (light tier: `QA.md`), before any check runs; confirm commit or build, environment, isolated test data and prerequisites. A missing prerequisite makes a case Blocked, not Skipped.
- **Order:** fast and smoke checks first, then high-priority cases, then integration, regression and manual cases. Run independent suites in parallel when they share no fixtures.
- **Record every attempt:** case ID, date, build, status, actual vs expected, evidence path. Each evidence file holds one command, run from the project root, and starts with `$ ` and that command exactly as run, quotes included, on one line, so it re-runs from the root without edits; anything longer goes in a script under `checks/` that the line runs. Never abbreviate the command, rebuild it from arguments or replace it with a placeholder. Record the command's own exit code: redirect its output straight into the evidence file, never through a pipe. A check that needs setup (an extracted old version, a generated input file) does that setup inside the command or script it runs, so it re-runs from a clean checkout; scratch files it creates outside `qa/<slug>/` it also removes. Save small text evidence (log excerpts, query output, timing data) under `evidence/`. Link large artifacts instead of copying them. Never store secrets, credentials or personal data.
- **On failure:** confirm it reproduces: run it once more and save that run as its own evidence file, linked next to the first (a rerun whose output is not saved is no evidence, so never write that it reproduced without one; do not retry until it passes). Record a defect D-n: the inputs that ran → what they returned, against the expected result; the evidence command as its steps; the location. Name the inputs, never a range they fall in: the defect's title too is those inputs and what they returned ("`-3` → accepted"). A wider claim ("every negative quantity is accepted") needs a code line that covers every input it names; otherwise write "on the inputs that ran". Stop only the cases that depend on it (cases that share no state with it still run), and tell the user.
- **A broken check script:** if a failure comes from the script, not the product, record that attempt as a script defect, save the corrected script under a new name and run it as the next attempt.
- **After a fix:** retest the failed case, rerun the scenarios the fix's diff can affect, and write down that retest scope and why.
- **Manual cases:** give the user, in chat, the exact steps in full (never only a pointer to a file) and what to report back, and write the same steps into the report (light tier: the Manual steps line of `QA.md`) so they outlive the chat. Until the user reports, the case is Blocked ("awaiting user report"). Record their outcome as "reported by user" with the evidence they provide. If the approved steps would also pass on the old behavior (a 60-item order is refused under an old 20-item cap and a new 50-item cap alike), say so, and propose in chat a step that would fail on it, in this form: `Proposed (needs approval): <step> → <result on the new behavior>; on the old behavior <what would differ> (predicted, not run)`. If you ran the old version, cite that evidence in place of "predicted, not run". Keep that proposal out of the plan files, but state the limit in the recommendation, so a later pass of that case is not read as proof of the change.
- **Open questions:** a case whose expected result depends on an unanswered Q-n is Blocked; ask the question again on the summary's Questions line.
- **Probes outside the plan:** read-only only. Save their evidence like any other, record them under "Findings outside the plan" in the report, those that found nothing included, and propose in chat the cases they suggest, marked "needs approval". A finding never becomes a request to the user; the only checks you ask the user to perform are approved manual cases.

## 5. Report

Write `QA-REPORT.md` from [../templates/qa-report.md](../templates/qa-report.md) (light tier: fill the existing `QA.md` in place: only the Result and Evidence cells, attempt rows and the lines below the table change, and no template `<!-- -->` comment is copied into it). Add `Executed <date>` to the plan's status line after the approval date, with a link to the report, even when cases are still Blocked; a later run adds its own date. Evaluate exit criteria against actual evidence only. Recommend Ready, Not ready or Conditional with the rationale, citing case and defect IDs rather than restating behavior; the user owns the release decision and the acceptance of residual risk.

End with a short chat summary. You may open it with one sentence, in this form only: `<Ready | Not ready | Conditional>: <the case and defect IDs that decide it>` ("Not ready: C-3 and C-4 failed (D-1, D-2)."). State behavior only on its Results line, each case as the inputs that ran → what they returned, and why a defect happens only as its cause on the Defects line: the code line that does it and what that line does, read from the code. Anywhere else in chat, refer to cases and defects by ID, and never say what the failing inputs have in common ("orders with a coupon", "amounts between 10 and 20"): that is a rule, not a result. Questions go on their own line, and proposals needing approval may follow the summary. In a question's options and reasons, in a proposal and on the Residual line too, a statement of what the code or the base version does cites its line or names the input that ran, even when an earlier message already did; a consequence nobody ran is a "could" ("the customer could be charged twice"), never a fact.

```text
QA executed: <change> → <Ready | Not ready | Conditional>
  <counts by latest status> · <open defects> (<defects found → fixed → retested>)
  Results: <case>: <each input that ran → what it returned; for a test suite, the totals it printed> · <case>: ...
  Defects: <D-n>: <the inputs that ran → what they returned> · cause: <file:line: what that line does> · <D-n>: ... (or "none")
  Blocked/Skipped: <case>: <reason and what is needed; for manual work, the full steps, not a pointer>
  Questions: <Q-n>: a) <what should happen> b) <...> · today: <file:line: what it does, or the input that ran → what it returned> · I recommend <a | b> (<why>)
  Residual: <what did not run or was accepted → what could go wrong; a risk, not a result>
  Outside the plan: <finding> → proposed <case> (needs approval)
  Report: qa/<slug>/QA-REPORT.md
```
