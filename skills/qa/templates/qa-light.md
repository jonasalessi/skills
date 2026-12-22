# QA: <change>

- Status: <Approved YYYY-MM-DD | Approved YYYY-MM-DD · Executed YYYY-MM-DD>
- Objective: <what is validated, and why it matters>
- Mode: <from-spec | verify> · Source: <spec, issue or PR> · Basis: <branch @ commit>
- Risks: <R-1 High/Med/Low: failure mode → impact; one line each>

<!-- Design columns (ID to Evidence) are filled when planning. When executing, fill Result and add the evidence file link to the Evidence cell, keeping its approved text. A retest adds a new row "C-1 attempt 2" that repeats C-1's approved Type, Check, Source and Expected word for word; only Evidence and Result differ. Never overwrite a result. Each evidence file holds one command, on its first line after `$ `, exactly as run from the project root. -->

| ID | Type | Check | Source | Expected | Evidence | Result |
|---|---|---|---|---|---|---|
| C-1 | <happy / edge / failure / regression> | <what is verified> | <spec § or AC, F-n, issue, file:line, or regression> | <observable result> | <what proves it> | <Not run / Passed / Failed / Blocked / Skipped: reason> |

Defects: <D-n: inputs that ran → what they returned, vs expected; steps: the evidence command; location; status, or "none"> <!-- write "none" rather than omitting it once executed -->

Findings outside the plan: <read-only probe → what it returned, evidence path; not a result> <!-- list probes that found nothing too; write "no probes run" if none ran -->

Manual steps: <C-n: the approved steps in full and what to report back; nothing added (extra steps are proposals, in chat)> <!-- omit if no manual check is pending -->

Recommendation: <Ready | Not ready | Conditional>: <rationale citing case and defect IDs, not restating behavior>. Untested: <cases or risks, or "none">. The release decision is the user's.
