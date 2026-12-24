# Evaluation of the qa skill

Measures `skills/qa` after a change and compares it with a fixed baseline: **round 36** (commit `ddaa047`, 2026-12-24), 931 of 948 points.

In Claude Code, in this repository:

```
/qa-bench          all 16 tests
/qa-bench quick    4 tests: e2, e7, e16 and e21 (one change over several repositories)
/qa-bench e16 e18  only these tests, without a verdict
/qa-bench resume <round>
```

The command never changes the skill and commits nothing.

## How a round works

1. The skill text is copied, and each test gets four fresh start folders with that text in them.
2. Every sample is one headless run of Claude Code (`claude-opus-5-6`, effort `medium`, both set in `tests.json`) with the prompt a user would type, and an approval as the second turn.
3. Independent graders check every sample against fixed checks. They don't know the baseline or what changed.
4. The missed checks are counted and compared.

| Mode | Points | Time | Share of a five-hour window (Max plan) |
|---|---|---|---|
| full | 948 | about 1 hour | about 70% |
| quick | 296 | about 30 minutes | about 20 to 25% |

Time and usage are estimates from round 36. When a usage window is 90% full, no further test starts; `resume` continues later.

## The verdict

The same text doesn't score the same every time, so the line is a number of missed checks and not a perfect score.

| Missed checks | full | quick |
|---|---|---|
| as good as the baseline, or better | up to 17 | up to 8 |
| unclear: the tests that dropped run once more, and both runs are averaged | 18 to 24 | 9 to 14 |
| worse | 25 or more | 15 or more |

Round 36 missed 17. Round 33, the version before it, missed 25. The limits are a judgement: round 36 itself was measured only once. A quick round finds a clear drop, not a small one.

Whatever the total says, a check that all four baseline samples passed and that is now missed twice or more is listed as a likely regression.

## Before you compare

- Don't edit `skills/qa` while samples run. The runner notices it and discards the samples of that test.
- The samples load the skill through `~/.claude/skills/qa`, which must link to this repository (`scripts/link-skills.sh`).
- Another model, effort or version of Claude Code can move the score without any change to the skill. Each result file names all three.
- e20 and e21 were used to choose the changes of round 36, so they are no longer blind tests.

## Files

| Path | What it is |
|---|---|
| `tests.json` | tests, prompts, number of checks, limits of the verdict |
| `baseline.json` | the missed checks of the baseline |
| `expectations.md`, `expectations-cdd-lint.md` | the checks, with the planted bugs |
| `fixtures/` | builds the start folders; `cdd-lint` is fetched from GitHub once |
| `graders/` | one brief per test, and `common.md` for all |
| `bin/bench.py` | runner and score |
| `results/` | one small file per scored round |
| `local-paths.txt` | not in git: folders on your machine that the samples must not read, one per line |

Rounds are kept in `~/.cache/qa-bench/rounds` (set `QA_BENCH_HOME` to move them). They can be deleted once scored.

The samples run in a macOS sandbox that hides this folder, the git history of this repository and other rounds, because all of them hold the answers. e5, e6 and e8 have a few later checks that are graded but don't count.

It needs macOS, Claude Code, git, Node 24, Python 3, Go, Rust, Java, Ruby, Perl and sqlite3.

## A new baseline

Only when you decide so: put the missed checks of the new round into `baseline.json` with its commit, and set the limits in `tests.json`.
