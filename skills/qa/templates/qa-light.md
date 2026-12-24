# QA: <change>

- Status: <Approved YYYY-MM-DD | Approved YYYY-MM-DD · Executed YYYY-MM-DD>
- Objective: <what is validated, and why it matters>
- Mode: <from-spec | verify> · Source: <spec, issue or PR, or "no spec or issue; commit message <hash>"> · Basis: <branch @ commit>
- Scope: in <...> · out <...>
- Conformance: <AC-1 Implemented file:line · AC-2 Divergent file:line · Extra, Cost and Stale items → R-n or F-n> <!-- verify mode, as sent with the proposal -->
- Risks: <R-1 High/Med/Low: failure mode → impact (basis, as approved); one line each>
- Strategy: <as approved> · Tier: Light (<why>)
- Data and environment: <as approved>
- Exit: <as approved> · Stop rules: <as approved>
- Spec findings: <F-n → assumption> <!-- omit if none -->
- Questions: <Q-n (the AC-n, REQ-n or F-n it comes from): options; today: <file:line, or input → result; what the base version did>; recommendation → affected cases; or the user's answer and its date> <!-- omit if none -->
- Runs: <attempt 1: date, branch @ commit · attempt 2: date, @ commit, what was rerun and why> <!-- once executed -->

<!-- Design columns (ID to Evidence) are filled when planning. When executing, fill Result and add the evidence file link to the Evidence cell, keeping its approved text. A retest adds a new row "C-1 attempt 2" that repeats C-1's approved Type, Check, Source and Expected word for word; only Evidence and Result differ. Never overwrite a result. Each evidence file holds one command, on its first line after `$ `, exactly as run from the project root. -->

| ID | Type | Check | Source | Expected | Evidence | Result |
|---|---|---|---|---|---|---|
| C-1 | <happy / edge / failure / regression> | <what is verified> | <spec § or AC, F-n, issue, file:line, or regression> | <observable result> | <what proves it> | <Not run / Passed / Failed / Blocked / Skipped: reason> |

Defects: <D-n High/Med/Low, status: `<input that ran>` → what it returned, for each input, with no title in words; expected; "rests on F-n" when only that assumption says what to expect; steps: the evidence command; location (when two programs disagree, the line on both sides and which one breaks the source); base: what it returned for them, or "not run" → regression | older gap | new | unknown; or "none"> <!-- write "none" rather than omitting it once executed -->

Findings outside the plan: <read-only probe → what it returned, evidence path; not a result> <!-- list probes that found nothing too; write "no probes run" if none ran -->

Manual steps: <C-n: the approved steps in full and what to report back; nothing added (extra steps are proposals, in chat)> <!-- omit if no manual check is pending -->

Recommendation: <Ready | Not ready | Conditional>: <rationale citing case and defect IDs, not restating behavior>. Untested: <cases or risks, or "none">. Limits: <each case, manual ones included, whose steps also pass on the base version or never reach the change: its pass does not show that the change works or is deployed; or "none">. The release decision is the user's. <!-- after a retest add a new dated line; the earlier one stays -->
