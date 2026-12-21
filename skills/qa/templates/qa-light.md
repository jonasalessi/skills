# QA: <change>

- Status: <Approved YYYY-MM-DD | Executed YYYY-MM-DD>
- Mode: <from-spec | verify> · Source: <spec, issue or PR> · Basis: <branch @ commit>
- Risks: <R-1 High/Med/Low: failure mode → impact; one line each>

<!-- Design columns (ID to Evidence) are filled when planning. When executing, fill Result and add the evidence file link to the Evidence cell, keeping its approved text. A retest adds a new row (e.g. C-1 attempt 2); never overwrite a result. Each evidence file holds one command, on its first line after `$ `, exactly as run. -->

| ID | Check | Source | Expected | Evidence | Result |
|---|---|---|---|---|---|
| C-1 | <what is verified> | <spec § or AC, F-n, issue, file:line, or regression> | <observable result> | <what proves it> | <Not run / Passed / Failed / Blocked / Skipped: reason> |

Defects: <D-n: expected vs actual, location, status, or "none"> <!-- write "none" rather than omitting it once executed -->

Findings outside the plan: <read-only probe → what it returned, evidence path; not a result> <!-- list probes that found nothing too; write "no probes run" if none ran -->

Manual steps: <C-n: exact steps and what to report back> <!-- omit if no manual check is pending -->

Recommendation: <Ready | Not ready | Conditional>: <rationale>. Untested: <cases or risks, or "none">.
