---
name: security-audit
# ADAPT description: name the project and its actual surfaces, and the
# packages whose change triggers this skill. Example: "Threat-model and audit
# <project>, a commit range or a PR for exploitable behaviour. Covers the
# surfaces a code-analysis CLI actually has, being a hostile repository under
# analysis, the config file, the git subprocess, the installed pre-commit
# hook, the parsers, the CI and release workflows and the module dependencies.
# ... or when a change touches internal/git, internal/githook, config loading,
# path resolution or a workflow."
description: Threat-model and audit a repository, a commit range or a PR for exploitable behaviour. Builds the threat model from the surfaces the project actually has (inputs it parses, files it writes, processes it runs, network it touches, hooks it installs, CI and release plumbing, dependencies), reproduces with canaries in a disposable directory, and reports findings by severity. Use for a dedicated security review, or when a change touches file or path handling, subprocesses, parsers, auth, hooks or a workflow.
metadata:
  author: Jonas Alessi
  reference: Entry point for the security-audit mode of the pipeline skill from the same set
  version: a1f89ff
---

# Security audit

This skill is an entry point. The procedure lives in the `pipeline` skill,
so that the project profile is built before the audit starts.

Run the `pipeline` skill with the arguments `security-audit` followed by
the scope you were given: a PR number, a commit range, or nothing for the
whole repository.

Do not audit from this file, and do not read the procedure directly
without the pipeline: the audit needs the profile from pipeline Step 0.
