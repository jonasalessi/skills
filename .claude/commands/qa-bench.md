---
description: Runs one evaluation round of the qa skill in skills/qa and compares it with the baseline (round 36)
argument-hint: "[quick | full | resume <round> | <test>...]"
disable-model-invocation: true
---

Run one evaluation round of the `qa` skill as it is in `skills/qa` now, and tell me whether it is as good as the baseline. Arguments: `$ARGUMENTS` (none means `full`).

The kit is `skills-evaluation/qa`; `python3 skills-evaluation/qa/bin/bench.py --help` lists its commands. Read `skills-evaluation/qa/README.md` first.

## Rules

- Change nothing in `skills/qa`, and nothing in the checks, grader briefs, fixtures or `baseline.json`. Commit nothing. This round only measures.
- Never read a sample, a grade or a check to explain a score away. A miss counts as the grader gave it, a strict one too. If a grade looks wrong, say so next to the result.
- No ruling is added while a round runs.
- Rerun a test only when the score command says so, and once.

## Steps

1. Tell me in one line what differs from the baseline (`git diff --stat <skill_commit from baseline.json> -- skills/qa`), which mode runs, and its rough time and usage from the README. Remind me not to edit `skills/qa` and to keep the Mac awake with the lid open until the samples have finished. Don't wait for an answer.
2. Start the samples in the background: `caffeinate -i python3 skills-evaluation/qa/bin/bench.py start` with `--quick` for `quick`, `--tests <test>...` for named tests, or `resume <round>` in place of `start`. Its first line names the round.
3. When it ends with tests still open because of the usage limit, grade what has finished, tell me when the window resets, and continue with `resume` after that. Any other error: show it to me and stop.
4. `bench.py briefs <round>` writes the grader briefs that are still needed. Start one general-purpose agent for each `brief:` line, at most six at a time, with exactly this prompt:
   > You are an independent, skeptical grader. Your full brief is in the file <path>. Read it first and follow it exactly. Your final message is the report.

   Give a grader nothing else: not the baseline, not what changed, not what you expect.
5. When a grader is done, check with `bench.py status <round>` that its grades were read. If its file is missing or broken, ask the same grader to write it again from its own report.
6. `bench.py score <round>`. When it says UNCLEAR, run the command it prints, grade that round too, and score both together. That result is final.
7. Report.

## Report

Start with **TL;DR**: the verdict in one sentence, with the points and the missed checks against the baseline. Then:

- the table from the score command
- each missed check: test, sample, and the grader's reason in one line
- the likely regressions, if any, with the line of the skill that probably causes each
- what the graders noticed that no check covers, at most five points

When the result has fewer misses than the baseline, offer to make it the new baseline, and leave the decision to me. When it is worse, name the change that most likely caused it, and change nothing.
