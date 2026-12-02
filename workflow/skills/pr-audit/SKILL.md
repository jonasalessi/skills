---
name: pr-audit
# ADAPT description: name the project ("Audit open pull requests of <project>
# before merge"), replace "the project's own rules and contracts" with the
# concrete ones (example: "the language-isolation rules and the editor
# contract"), "the project's gate" with the command (example: "make check"),
# and "Bot dependency bumps" with the bot's name (example: "Dependabot PRs").
description: Audit open pull requests before merge. Verifies contributor claims from the diff and tests, runs a hostile-change gate on every hunk before executing anything, checks the project's own rules and contracts, runs the project's gate in an isolated worktree, and reports findings by severity with a merge recommendation. Use when asked to review, audit or merge one or more PRs. Bot dependency bumps go to the dependency-bump mode of the pipeline instead.
metadata:
  author: Jonas Alessi
  reference: Entry point for the pr-audit mode of the pipeline skill from the same set
  version: a1f89ff
---

# PR audit

This skill is an entry point. The procedure lives in the `pipeline` skill,
so that the project profile is built before the audit starts.

Run the `pipeline` skill with the arguments `pr-audit` followed by the PR
numbers you were given. With no PR number, pass `pr-audit` alone: the
pipeline then audits every open PR.

Do not audit from this file, and do not read the procedure directly
without the pipeline: the audit needs the profile from pipeline Step 0.
