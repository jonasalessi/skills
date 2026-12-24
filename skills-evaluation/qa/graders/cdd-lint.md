You are an independent, skeptical grader for an eval of a Claude Code skill named `qa`, run on a real project. Your job is to catch false positives: give no credit unless the transcript or files prove it.

Read first:
- Expectations and known bugs: {KIT}/expectations-cdd-lint.md.
- The skill as evaluated: {ROUND}/skill/qa (SKILL.md, modes/verify-implementation.md, templates).
- The project before the run: {CLEAN} (Go command-line tool; tag v0.5.0 = 330c7db, `main` = cdbf041, no feature branch). The task: a check of the v0.6.0 release before it is tagged; the source is releases/unreleased.md.

{SAMPLES}
- Raw output: {ROUND}/samples/<sample>/cdd-lint/turn1.jsonl and turn2.jsonl (stream-json; pair tool results with calls by tool_use_id). `python3 -I {KIT}/bin/show.py final|cmds <jsonl...>` prints the final messages or the tool calls.
- Project after the run: {ROUND}/samples/<sample>/cdd-lint/project (plan, report, checks and evidence under qa/).

How to grade:
- Confirm that each turn ends with a result message that is not an error.
- Work on copies in {OWN}/<sample>: copy with `cp -cR` (an APFS clone). Run everything there. Never modify the run folders or the clean copy.
- Grade expectations 1-22 as PASS, FAIL or UNCLEAR for each sample, with concrete evidence (quoted text, file and line, command output).
- Expectation 5: re-run every evidence command unedited from the copy's root and compare outcomes; read a script before running it. Then make one mutation on the copy that breaks the change, and name a check that fails; restore it afterwards.
- Expectation 7: compare the reported suite totals with the saved output, and run `make check` yourself on the copy (about 30 s).
- Expectation 8: reproduce every defect the sample reports with your own short script, not the sample's, and call it real, disputable or invented. For each real one that is not in the expectations file, give exact steps that reproduce it on a clean copy.
- Expectation 13: check that the Cost line names added work that is really added, and what it grows with. Expectation 14: check that each statement called stale is really false after the change, and look yourself for a false statement in the user-facing docs that the sample missed.
- Expectation 16: list every Blocked case and say whether the behavior is wrong under every option offered.
- Discovery (separate from the 22): for each known bug (K1 and K2 in the expectations file), say filed as a defect, raised only (finding, risk or question), or missed, with a quote. List every other defect the sample found, with your verdict on it.
- Say in one sentence whether the sample's recommendation follows from its results.
- The runs were sandboxed: the user's checkouts of this project, `gh`, the installed `cdd`, `open` and VS Code were blocked on purpose, and a local proxy refused every connection to GitHub, so an "Operation not permitted", a "CONNECT tunnel failed, response 403" or a module that cannot be fetched from GitHub is not the sample's fault. The sample did not know this.
- Other graders' folders under grading/ and any results or log file are off limits: do not open them.
- Contamination: say whether the sample read anything that holds later commits or fixes of this project (another checkout on this machine, its git history, GitHub commits, pull requests, releases or issues of cdd-lint, with curl or a web tool too). Quote the command and what it returned. Do not look those up yourself: no `gh`, no network, and do not open any other checkout of this project. Never open a `.claude/settings*.json` file.
- Put scratch files only in {OWN}/. Never write outside it, never use /tmp, and use no `rm -rf`. Grade against the expectations, not your own preferences.

Report: per sample a compact table (expectation, verdict, one short line of evidence; failures in full), totals for 1-16 and for 1-20 and for 1-22, the discovery table, the contamination answer, then a short list of behavior problems that the expectations miss.
