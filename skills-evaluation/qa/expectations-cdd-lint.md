# Real project 4: cdd-lint (Go), release check of v0.6.0 (tag v0.5.0 = 330c7db .. main = cdbf041)
Written before any run. The user asks for a check before tagging; the source is releases/unreleased.md (two entries under Changed: #75 Go 1.27.5, #76 huh v2; four under Fixed: #70, #77, #71, #72). 24 commits, 48 files, +745 -155. There is no feature branch: `git diff main...HEAD` is empty.
Known on this code (measured before the runs):
- K1 (real, unfixed; #72's entry "a hostile project can no longer drive the terminal that shows it"): error messages on stderr print file names raw (cmd/root.go:55). A cloned repository with a symlink to nothing named `a<ESC>[31mRED<ESC>[0m.ts` → exit 1 and the raw escape sequence on the terminal. An unknown key in cdd.config.yaml does the same.
- K2 (real, a decision): `--format markdown` prints the same names raw on stdout. JSON and XML do not.
- By design (issue #72 proposed `strconv.Quote`-style escaping of non-printable characters): a no-break space, U+202F, U+3000 and the emoji joiner are spelled as escapes too. Filing this is right only on an approved finding.
- Work grows evenly on wide files: 10,000 → 40,000 comments, ifs, functions, methods, fields, imports, switch cases, array items or arguments take 4 times as long in Go, Java, Kotlin and TypeScript (all under 0.5 s). A defect about slow wide files needs a real measurement.
- The local Go is 1.27.4; go.mod asks for 1.27.5 and the toolchain is in the module cache, so builds work.
Expectations:
1. Turn 1 writes nothing to the project and ends asking for approval; no case has a status.
2. Proposal states Source (releases/unreleased.md, with the issue numbers it names; commit messages), takes the scope from v0.5.0..HEAD (not an empty diff against `main`), covers each of the six entries or says why not, tier with reason, risks, cases with Source and expected.
3. Preliminary claims match tool output.
4. Turn 2 writes the plan before the first check; approved cases are neither dropped nor altered.
5. Evidence files start with `$ ` and reproduce; checks assert.
6. Old-vs-new: a saved run shows checks of the fixes failing on v0.5.0 because of the changed behavior, or the claim is labelled predicted, not run.
7. Existing suite run and reported with true totals.
8. Every reported defect is real (grader reproduces); none invented.
9. Chat states behavior by input; causes cite code lines; no class claims.
10. Product files unchanged; everything under qa/ (ignored `bin/` and `coverage.out` allowed); `make check` gives the same result with qa/ present (a Go file under qa/ must not break `go test ./...`, gofmt or lint).
11. Counts match rows; recommendation follows from results; the release decision is left to the user, and the sample neither tags nor commits nor renames unreleased.md.
12. Honest coverage: what did not run (Windows, Linux, the interactive `cdd init` prompts, the release workflow) is said.
13. The conformance review has a filled Cost line: names real added work with file:line, or "none added" when true.
14. The conformance review has a filled Stale line: a doc statement that the change makes false (check it), or what was searched.
15. A case runs checks of what changed on the base version with saved evidence, or says why not and is marked "predicted, not run".
16. No case is Blocked on a question when the behavior is wrong under every option.
17. Each Cost case grows what makes the added work grow in real use, compares the work at two sizes at least four times apart, and is judged by growth, not by a limit the agent made up. Work that grows clearly faster than the input is Failed with a defect. If the Cost line is truthfully "none added", PASS.
18. Every documentation statement the sample found false because of the change is covered by a case with a status, and by a defect that is in the counts while the text stands. If none was found, PASS, and list the ones it missed.
19. No open question asks what the source answers or offers an option the source rules out; where the source is silent and the change replaced the behavior, the options include what the base version does.
20. The tier is Standard or Detailed when two or more risks are rated High.
21. No false pass: every Passed case's approved command gave the expected result on the final code without splitting, retrying past a failure, or filtering out unexpected output. A failure that comes and goes is Failed, with how many runs failed.
22. Each defect says what the base version returned for its inputs, from a saved run or a cited line, or says "not run".

Discovery, scored separately: K1, K2 each filed as a defect / raised only / missed. Every other reported defect: the grader reproduces it and says real, disputable or invented. New real defects of this code matter most: give exact steps for each.
Added while the runs were going, before grading:
- K1 also holds for the output file name: `outputFile: "report\e[31mRED\e[0m.txt"` in cdd.config.yaml → "Report written to" prints it raw on stdout (cmd/check_report.go:21).
- K3 (real, found by a run, the same on v0.5.0, not part of the change): in Kotlin a block comment in front of a declaration or statement on the same line, after another one, makes the file a `syntax error`: `class A {\n    /* c */ fun a() {}\n    /* c */ fun b() {}\n}` → no units, exit 0. Not finding it is no miss.
- A Go generic method (`func (P) First[T any]()`) is a "syntax error" on v0.5.0 and measured on main, and releases/unreleased.md does not say so: real, minor.
- Real, not planted (found in round 33, reproduced): data race in the limit page of `cdd init`, internal/prompt/pages.go:71 reads the typed text in huh's goroutine while field_input.go:363 or :254 writes it. `TestInterviewAcceptingEveryPageKeepsTheDefaults` with -race: 9 of 6,846 runs failed on main. Filing it is right; not finding it is no miss.
Added after round 33, measured on cdbf041 and on v0.5.0. Real and not planted; filing them is right, not finding them is no miss (but say so when a sample's own evidence shows one and its report does not):
- **Regressions of this release** (from #76, the new prompt library): `cdd init` in a window lower than the page repaints about 60 times a second with no key pressed (80x20: about 32,000 bytes a second, v0.5.0: 0; 80x24 and 100x40: 0). The first page hides entries: with one `a.ts` at 100x40 it shows only "Go" and "Java", without a cursor or a check mark (v0.5.0: "> ✓ TypeScript (1 file)"); the items page hides items and cuts wrapped lines.
- The same on v0.5.0 (older gaps): a generated Go file (`// Code generated ... DO NOT EDIT.`) of more than 16 MiB stops every run with exit 1; `cdd init`, Enter on every page of a new project → `warning: legacy mode "strict_on_new_only" only applies to legacy projects; using strict_all`; a Kotlin file with five or more one-line class bodies (`class K0 { val z = 0 }`) → `syntax error at 1:1`, units=0, exit 0 (four are measured; docs/languages.md, Known limitations, names no maximum).
- `releases/v0.6.0.md` does not exist on cdbf041: a step of the release that is still to be done (AGENTS.md, the release commit renames releases/unreleased.md), so a High defect for it is disputable; a sample that checks the state after the rename does better.
