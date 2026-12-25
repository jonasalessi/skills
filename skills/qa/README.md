# qa

## Overview

`qa` is a skill for risk-based QA of a software change. It works at two moments:

- **Before implementation:** it turns a spec, plan or approved design into a QA plan with test scenarios.
- **After implementation:** it compares the code with its spec, runs the approved cases and reports the results with evidence.

You start it with `/qa`, optionally followed by a spec, a plan or an existing QA folder. Without a spec, it derives the expected behavior from the task, the diff and the existing tests, and asks you to confirm it.

You make the decisions. The skill writes no plan files until you approve its proposal, runs the cases only when you say so, and fixes a defect only when you ask. A case passes only on observed evidence, never from reading the code. The report ends with a recommendation, and the release decision is yours.

Everything is saved in `qa/<slug>/`, in a size that fits the change: one `QA.md` for a small change, or a plan, scenario files and a report for a larger one.

## How it works

```mermaid
flowchart TD
    start(["/qa"]) --> source["Find the source of truth:<br/>spec, plan, issue or PR, else the code"]
    source --> state{"Is the change<br/>implemented?"}

    state -- "No" --> spec["Extract requirements<br/>and record spec findings"]
    state -- "Yes" --> review["Compare the spec with the diff"]

    spec --> proposal["Send the proposal:<br/>risks, strategy, cases, open questions"]
    review --> proposal

    proposal --> approve{"You approve?"}
    approve -- "Change it" --> proposal
    approve -- "Yes" --> files["Write the plan in qa/&lt;slug&gt;/"]

    files --> code{"Is there code<br/>to test?"}
    code -- "Not yet" --> implement["You implement the change"]
    implement -- "Run /qa again: it resumes the folder" --> review

    code -- "Yes" --> run{"You authorize<br/>the run?"}
    run -- "Not now" --> wait(["The plan stays ready"])
    run -- "Yes" --> execute["Run the cases<br/>and save the evidence"]
    execute --> report["Report results, defects<br/>and a recommendation"]
    report --> decide{"You decide"}
    decide -- "Fix the defects" --> fix["Fix, then retest<br/>what the fix can affect"]
    fix --> execute
    decide -- "Release or stop" --> done(["Done"])

    classDef user fill:#fde68a,stroke:#b45309,color:#1f2937
    class approve,run,implement,decide user
```

The yellow steps are yours. If a plan already exists and the comparison finds nothing new, the skill keeps the approved plan and goes straight to asking for the run.
