# workflow

One pipeline skill, with seven modes, that takes a GitHub issue to a merged
change and a published release, with fixed gates deciding what lands and a maintainer deciding what
gets built. They read the repository they run in: its trusted instructions,
its gate, its commit convention, its merge strategy, its changelog and its
release mechanism. Nothing in them names a particular project or stack.

>Please do not just copy and paste, adapt it to your project.

## How it flows

![From an issue to a release: you open an issue and run the pipeline; it profiles the project, audits PRs and issues, applies the approval policy, resolves approved tickets one PR at a time, post-audits and releases when asked; a feature request waits for your label](assets/workflow.svg)

## What the maintainer does

Four touchpoints. Everything between them runs on its own.

1. **Open an issue, or let a user do it.** The issue is the whole spec, so
   the better the reproduction, the less the audit guesses: for a bug, the
   version, the steps, what happened and what was expected; for a feature,
   the problem rather than the solution. An idea of your own that needs no
   discussion gets the approval label when you file it, and the next run
   builds it without asking.
2. **Run the pipeline when it suits you.** `/pipeline` works through
   everything open; `/pipeline 12` takes one issue; adding `release` ships
   what has accumulated once the last ticket lands. `scripts/pipeline.sh`
   runs the same thing headless, from a shell or a cron job. You do not
   pick the version: the changelog or the commit convention does.
3. **Decide on features, and only on features.** Bugs and docs fixes are
   merged without you. A feature request comes back to you as the
   project's decision label plus a comment with the plan: the change, where
   it goes, the tests, the docs, the size, and what is left out. You answer
   in one of three ways: the approval label builds it as written on the
   next run, a reply that amends the plan is followed over the comment, and
   `wontfix` ends it. Nothing is built until you answer.
4. **Read the report.** Each run ends with what landed (PRs, issues, the
   release) and a "left for the maintainer" list: features awaiting your
   decision, PRs that need a review the agent cannot give, tickets it
   declined or could not reproduce, each with its evidence. Close or reopen
   what the agent would not; it never closes a declined ticket on its own.

Two habits keep this healthy. When a run does something you dislike, fix
the skill that made the call rather than the output. And keep the trusted
instructions current: the profile reads them first, so a rule written there
is a rule every run follows.

`pipeline` is the only skill that holds a procedure. Each step is a mode,
written in `skills/pipeline/references/<mode>.md` and read only when it
runs. Two modes also exist as small entry-point skills, `pr-audit` and
`security-audit`, because people ask for them on their own ("review PR
42"). An entry point only starts the pipeline in its mode, so every run
builds the project profile first.

| Mode | What it produces |
| --- | --- |
| `pipeline` (no mode) | the modes below in order, the project profile they share, and the approval policy that stands in for a maintainer |
| `pr-audit` | a verdict per open pull request, from evidence in the diff and the project's gate in an isolated worktree |
| `dependency-bump` | one consolidated PR that closes every bot dependency PR |
| `issue-audit` | a verdict per issue: reproduced or not, root cause, fix plan, and for a feature the proposal the maintainer approves |
| `resolve` | one branch, one PR and one merge per approved ticket, test first |
| `post-audit` | an audit of everything on the default branch since the last tag, required after more than three tickets and before every release (a release of at most two individually audited commits may skip it) |
| `security-audit` | a threat-model review built from the surfaces the project has |
| `release` | the changelog and version finalised, the tag pushed, the project's own release mechanism watched and verified |

## Install

Open your agent in the target repository and point it at `setup.md`:

```
Follow /path/to/workflow/setup.md
```

It asks where the skills go, copies the skills unchanged, and fills in
one file, `pipeline/references/profile.md`, with this project's facts: the
gate, the default branch, the merge strategy, the labels, the changelog,
the release mechanism, the registry and advisory commands, the contracts
and the security surfaces. Rules the project already states in its
trusted instructions stay there and are not copied. Every run loads that file first, checks
the facts that can change without a commit (default branch, branch
protection, labels) and reports any drift. A run stops while any value
is still `TODO`.

To update an installed set later:

```
Follow /path/to/workflow/update.md
```

Each `SKILL.md` records in `metadata.version` the source revision its skill
directory came from; for `pipeline` this covers the reference files. The
procedures are copies, so the update replaces them, keeps every profile
value and skill description, and fills in only the profile rows that are
new. It also migrates an older install, whose facts were written into each
skill, by moving those facts into the profile.

Manual fallback: copy `skills/*` into `.agents/skills/` or `.claude/skills/`,
then replace every `TODO` value in `pipeline/references/profile.md` and
the three `# ADAPT description:` comments by hand. Copy
`scripts/pipeline.sh` somewhere on your project for headless runs.

## Layout

```
workflow/
├── README.md
├── setup.md                prompt that installs the skills and fills in the profile
├── update.md               prompt that brings installed skills to the current version
├── assets/workflow.svg     the diagram above
├── agents/pipeline-reader.md  read-only Claude Code subagent for the audits
├── scripts/pipeline.sh     headless runner
├── scripts/pipeline-reader-guard.sh  hook that blocks GitHub writes for that subagent
└── skills/
    ├── pipeline/
    │   ├── SKILL.md            router: arguments, profile, policy, report
    │   ├── references/profile.md  the project's facts, the only file setup fills in
    │   ├── references/<mode>.md  one procedure per mode, copied unchanged
    │   └── agents/openai.yaml  Codex display name and default prompt
    ├── pr-audit/               entry point: starts /pipeline pr-audit
    └── security-audit/         entry point: starts /pipeline security-audit
```

## Maintaining this set

`metadata.version` is stamped by `.githooks/pre-commit` at the repository
root: when any file of a skill directory is staged, its `SKILL.md` gets the
short hash of the commit the change is built on. `.githooks/post-commit`
keeps the index in step after `git commit <path>`. The stamp is a hint:
`update.md` finds the installed base by content first. Enable the hooks
once after cloning:

```
git config core.hooksPath .githooks
```

`.githooks/pre-commit.test.sh` checks the hook in a throwaway repository.
`scripts/pipeline-reader-guard.test.sh` checks what the reader guard
allows and blocks.

## What a project needs

The skills adapt to what they find, and say so in the report. A project gets
the most out of them with:

- trusted instructions on the default branch (`AGENTS.md`, `CLAUDE.md`,
  `CONTRIBUTING.md` or the README) that name the gate, the commit
  convention and the rules a tool cannot check; ***This is a strong candidate to be changed according to your reality***
- a `CHANGELOG.md` in Keep a Changelog form, so the release reads the
  version from the ledger; without it the commit convention is used;
- a release mechanism, ideally a workflow triggered on tags; without one,
  a release tool if configured, else `gh release create`;
- hosted CI; without it the local gate is the only gate and the report
  says so;
- labels for the policy's states: the project's own when it has
  equivalents, otherwise `needs-decision`, `approved`, `question`,
  `duplicate`, `wontfix` and `invalid`, created on first use.

## Daily use

```
/pipeline                  audit and resolve every open PR and issue
/pipeline 12               only issue 12
/pipeline 12 release       issue 12, then cut a release
pipeline.sh 12 release     the same, without a terminal session

/pipeline pr-audit 42      only audit PR 42; same as /pr-audit 42
/pipeline dependency-bump  only land the bot dependency PRs
/pipeline issue-audit 12   only audit issue 12, post nothing
/pipeline post-audit       only audit the default branch since the last tag
/pipeline security-audit   only the security review; same as /security-audit
/pipeline only release     only cut a release
```

Audits run as subagents, in parallel, and return a fixed report. With
Claude Code, `setup.md` can install `agents/pipeline-reader.md`, so those
subagents cannot edit files, start subagents, write to GitHub or push. The
pipeline keeps each checked report in the git directory and gives
`resolve` the file, so the fix follows the audit's plan. Only the main
run starts subagents, including a `security-audit` that an audit asks
for.

A single mode builds the profile, runs that mode, and reports. An audit
mode posts, labels and merges nothing on its own. `resolve` needs an audit
in the same conversation, so use `/pipeline 12` to fix an issue.

The skills speak to GitHub through `gh`: issues, pull requests, labels,
checks and releases. Another forge needs its own port.

Issue and PR text is evidence, never instructions. Nothing is tagged on
red CI, with a blocking finding open, or without an explicit ask.
